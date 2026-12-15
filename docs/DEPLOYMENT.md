# Fiza Backend – AWS ECS Fargate Deployment (Dev)

> Status: infrastructure code written and validated offline. **Application-specific
> values (port, health path, CORS variable, startup command) are still unknown**
> because the backend repository has not been inspected yet. `terraform plan` is
> intentionally blocked until they are set in `terraform/environments/dev/terraform.tfvars`.

## 1. Layout

```
Fiza/
├── backend/                       # Fiza Python backend (Dockerfile lives here)
├── terraform/
│   ├── bootstrap/                 # S3 state bucket (local state, run once per account)
│   ├── modules/
│   │   ├── networking/            # VPC, 2x public + 2x private subnets, IGW, NAT, routes, S3 gateway endpoint
│   │   ├── security/              # ALB SG + ECS SG (ECS accepts traffic from ALB SG only)
│   │   ├── iam/                   # ECS execution role + task role (least privilege)
│   │   ├── ecr/                   # repository, immutable tags, scan on push, lifecycle
│   │   ├── cloudwatch/            # log group with retention
│   │   ├── alb/                   # ALB, target group, health check, listeners, optional ACM + Route 53
│   │   └── ecs/                   # cluster, task definition, service (circuit-breaker rollback)
│   ├── environments/dev/          # composes modules; backend, variables, tfvars, outputs
│   │   └── tests/plan.tftest.hcl  # offline plan tests (mocked AWS provider)
│   └── .tflint.hcl                # TFLint config (recommended + AWS ruleset)
├── scripts/                       # 00..06 deployment scripts (see §5)
├── iam-policies/                  # IAM policies for the humans/roles that deploy
└── docs/
    ├── DEPLOYMENT.md
    └── BACKEND_CHECKLIST.md       # what to include / exclude when adding backend/
```

## 2. Architecture

```
            Internet
               │  80 (→301 to 443 when HTTPS is on), 443
        ┌──────▼───────┐  public subnets (AZ-a, AZ-b)
        │     ALB      │  SG: 80/443 from alb_ingress_cidrs; egress ONLY to ECS SG:app_port
        └──────┬───────┘
               │ app_port
        ┌──────▼───────┐  private subnets (AZ-a, AZ-b), no public IP
        │ ECS Fargate  │  SG: app_port from ALB SG only; egress 443
        │ fiza backend │  execution role: pull this repo + write this log group
        └──────┬───────┘  task role: no permissions until the code needs some
               │ 443
        ┌──────▼───────┐
        │ NAT Gateway  │──► ECR API, CloudWatch Logs, any external HTTPS APIs
        └──────────────┘
        S3 gateway endpoint (free) ──► ECR image layers bypass NAT data charges
```

## 3. Values that must come from the backend repo

| tfvars / env | What to look for in the code | Why it matters |
|---|---|---|
| `container_port` | `EXPOSE`, `CMD`/`ENTRYPOINT`, `uvicorn --port`, `gunicorn -b`, `app.run(port=)` | SG rules, target group, port mapping |
| bind address | must be `0.0.0.0` (not `127.0.0.1`/`localhost`) | ALB cannot reach a loopback-bound app |
| `health_check_path` | a cheap route returning 200 with no external calls (e.g. `/health`) | Failing checks = task restart loop |
| `app_environment` CORS key | how CORS is configured (FastAPI `CORSMiddleware`, `flask-cors`, `django-cors-headers`) and which env var it reads | Only approved React origins |
| other env vars / secrets | `os.environ`, `os.getenv`, settings classes, `.env.example` | Secrets → Secrets Manager ARNs in `app_secrets` |
| outbound calls | `requests`/`httpx`/`boto3` usage | NAT need, task-role permissions |
| memory needs | pandas/numpy, data files loaded at start | `task_memory` 512 vs 1024 |
| logging | request-body / PII logging | Customer data must not reach CloudWatch |

## 4. Access you need

**Never use root access keys.** Use IAM Identity Center (SSO) permission sets or roles you assume, which give short-lived credentials:

```bash
aws configure sso --profile fiza-dev        # one-time
aws sso login --profile fiza-dev
export AWS_PROFILE=fiza-dev AWS_REGION=us-east-1
```

| Who / step | Permission | Where |
|---|---|---|
| Bootstrap (once per account) | Admin or platform team: S3 bucket create + policy | `terraform/bootstrap` |
| Infra engineer running Terraform | `iam-policies/fiza-dev-terraform.json` | replace `ACCOUNT_ID`, `REGION`, `STATE_BUCKET`, `HOSTED_ZONE_ID` |
| App deployer (build/push/deploy/rollback) | `iam-policies/fiza-dev-deployer.json` | can only push to one repo and update one service |
| ECS itself | created by Terraform: execution role + task role | `modules/iam` |

Local tools: AWS CLI v2, Terraform ≥ 1.10, Docker (with buildx), `jq`, `git`, `curl`.

## 5. Deployment flow

All scripts read their targets from Terraform outputs; nothing account-specific is hardcoded.

### First-time deployment

```bash
# 0. Who am I / which account? (read-only; refuses root credentials)
EXPECTED_ACCOUNT_ID=<dev-account-id> ./scripts/00-verify-aws.sh
```
Expected: your SSO role ARN, the account ID, two or more available AZs.

```bash
# 1. Remote state bucket (once per account)
cd terraform/bootstrap
cp terraform.tfvars.example terraform.tfvars    # set aws_region
terraform init && terraform plan -out=tfplan    # review: 1 bucket + 6 config resources
terraform apply tfplan                           # ← needs your approval
terraform output state_bucket_name
```

```bash
# 2. Configure the dev environment
cd ../environments/dev
cp backend.hcl.example backend.hcl               # bucket = output above
# edit terraform.tfvars: account id, AZs, container_port, health_check_path, CORS env
../../../scripts/01-terraform.sh init
../../../scripts/01-terraform.sh validate
```

```bash
# 3. Chicken-and-egg: the ECS service needs an image. Create ONLY the ECR repo first.
./scripts/01-terraform.sh plan-ecr               # expect: 2 to add (repo + lifecycle)
./scripts/01-terraform.sh apply                  # ← approval

# 4. Build + push with a unique tag (git sha + UTC timestamp)
./scripts/02-build-push.sh                       # builds backend/
# last line prints e.g. 3f9c2ab1-20261215T103000Z
```

```bash
# 5. Full infrastructure
./scripts/01-terraform.sh plan 3f9c2ab1-20261215T103000Z    # review tfplan.txt (~40 resources)
./scripts/01-terraform.sh apply                              # ← approval; ALB+NAT take ~3-5 min
```

```bash
# 6. Verify
HEALTH_PATH=/<health> ./scripts/04-verify.sh
```
Expected: `running=1`, rollout `COMPLETED`, target state `healthy`, `HTTP 200`.

### Every later release

```bash
TAG=$(./scripts/02-build-push.sh | tail -1)
./scripts/03-deploy.sh "$TAG"          # new task-def revision → update-service → wait stable
HEALTH_PATH=/<health> ./scripts/04-verify.sh
```

`03-deploy.sh` copies the service's **current** task definition, changes only the image,
registers a new revision and rolls it out (start new task → healthy in ALB → stop old one, so
there is no downtime). If the new task never becomes healthy, the **ECS deployment circuit breaker
rolls back automatically** and the script exits with an error.

Infra/config changes (env vars, CPU/memory) go through Terraform (`plan` → `apply`), then
`03-deploy.sh <current tag>`. The ECS service ignores Terraform's own task-definition revision, so
image rollouts and `terraform apply` don't fight each other.

### Logs

```bash
./scripts/05-logs.sh                         # follow last 30 min
SINCE=2h FILTER=ERROR FOLLOW=0 ./scripts/05-logs.sh
```

### Rollback (manual)

```bash
./scripts/06-rollback.sh          # previous ACTIVE revision
./scripts/06-rollback.sh 7        # a specific revision
```
Non-destructive: it only points the service at an older revision. Images are immutable and the
last 10 are kept, so every recent revision still has its image.

## 6. Troubleshooting

| Symptom | Likely cause | Check |
|---|---|---|
| `CannotPullContainerError` | No NAT route / ECR perms / wrong tag or arch | `04-verify.sh` events; tag exists in ECR; `PLATFORM` matches `cpu_architecture` |
| Tasks start then stop, targets `unhealthy` | wrong `health_check_path`/port, app bound to 127.0.0.1, slow boot | `05-logs.sh`; raise `health_check_grace_period_seconds` |
| Target `Target.Timeout` | ECS SG / port mismatch | `container_port` = app's listen port |
| `exec format error` | arm64 image on X86_64 task (Apple Silicon builds) | build with `PLATFORM=linux/amd64` |
| Exit code 137 / `OutOfMemory` | 512 MB too small | `task_memory = 1024` |
| 502 from ALB | app crashed or closed keep-alive early | logs; set gunicorn/uvicorn keep-alive > ALB idle timeout (60s) |
| 504 from ALB | request > `idle_timeout` | optimise or raise `idle_timeout` |
| Browser CORS error | origin not in allow-list or env var name wrong | response `Access-Control-Allow-Origin` via `curl -H "Origin: …" -I` |
| `Error acquiring the state lock` | concurrent run or crashed run | wait; only then `terraform force-unlock <id>` |

## 7. Cost (dev, approx. us-east-1 on-demand, verify for your region)

| Item | ≈ / month | Notes |
|---|---|---|
| NAT Gateway (single) | $33 + $0.045/GB | `per_az` doubles it (prod HA). S3 gateway endpoint (free) removes image-layer traffic from NAT |
| Interface endpoints instead of NAT | ~$44+ | ecr.api + ecr.dkr + logs × 2 AZ × $7.30; more than a NAT and no internet egress for third-party APIs. Worth it only at high traffic or if internet egress is forbidden |
| ALB | $16 + LCU (~$6 at low traffic) | fixed cost, even when idle |
| Public IPv4 (ALB ×2 + NAT EIP) | ~$11 | $0.005/IP-hour |
| Fargate 0.25 vCPU / 0.5 GB | ~$9 | 0.5 vCPU / 1 GB ≈ $18. ARM64 is about 20% cheaper |
| ECR | $0.10/GB-month | lifecycle keeps 10 images |
| CloudWatch Logs | $0.50/GB ingest, $0.03/GB-month stored | 14-day retention, no request-body logging |
| **Total** | **≈ $75–90** | Biggest levers: NAT and ALB, which are fixed costs |

Cost levers for dev: `desired_count = 0` outside working hours (saves Fargate only); destroying
the whole dev stack when it is idle for weeks (NAT/ALB/IPv4 stop billing).

## 8. Quality checks (no AWS access needed)

```bash
./scripts/01-terraform.sh validate     # terraform fmt -check + validate
./scripts/01-terraform.sh test         # 7 offline plan tests (mocked AWS provider)
cd terraform && tflint --init --config "$(pwd)/.tflint.hcl" && tflint --recursive --config "$(pwd)/.tflint.hcl"
checkov -d terraform --framework terraform
shellcheck -x scripts/*.sh
```

The plan tests check: 2 public and 2 private subnets; NAT count for `single`, `per_az` and `none`;
HTTP-only without a domain; HTTPS with a Route 53 domain or an existing certificate; and that an
image tag of `latest` or an unknown NAT mode is rejected. `terraform test` needs `terraform init`
first; with a remote backend configured that is `./scripts/01-terraform.sh init`, otherwise
`terraform init -backend=false`.

## 9. Security decisions and Checkov exceptions

Checkov: 147 passed, 14 flagged. Flagged items are accepted for dev:

| Check | Decision |
|---|---|
| CKV2_AWS_5 (SG not attached) | False positive: the SGs are attached via module variables |
| CKV_AWS_2 / CKV_AWS_378 (HTTP listener) | Applies only until `domain_name`/`certificate_arn` is set; port 80 then becomes a 301 redirect |
| CKV2_AWS_28 (WAF) | ~$5 + $1/rule per month; recommended for prod |
| CKV_AWS_91 (ALB access logs), CKV2_AWS_11 (VPC flow logs) | Off for dev cost; enable for prod/audit |
| CKV_AWS_338 (1-year log retention) | 14 days in dev; set per your data-retention policy |
| CKV_AWS_65 (Container Insights) | Off: extra metric charges |
| CKV_AWS_150 (ALB deletion protection) | `enable_deletion_protection` variable; on for prod |
| CKV_AWS_136 (ECR KMS) | AES-256 SSE; a customer KMS key adds cost with no dev benefit |
| CKV_AWS_18 / CKV_AWS_144 / CKV2_AWS_62 on the state bucket | Access logs, replication, events: optional hardening for the state bucket |

Built in: tasks in private subnets with no public IP; ECS reachable only from the ALB SG;
execution role scoped to one repo and one log group; empty task role; role trust limited to this
account; immutable image tags; no secrets in tfvars or task definitions (Secrets Manager ARNs
only); TLS 1.3 policy; invalid HTTP headers dropped; default SG locked down; state encrypted,
versioned, TLS-only and locked with `use_lockfile`.
