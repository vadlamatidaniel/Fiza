# Backend upload checklist

The infrastructure is ready; deployment is blocked only on the backend code.
Put the Fiza Python backend in `backend/` (repo root), then ask for the Phase 1 review.

## Do NOT commit
- `.env`, `.env.*` (commit a `.env.example` with names only, no values)
- AWS keys, API tokens, passwords, private keys, `*.pem`
- Customer data extracts (CSV/Excel/Parquet with real customer or account data)
- Virtual environments (`venv/`, `.venv/`), `__pycache__/`, notebooks with output containing customer data

```bash
git status                     # review every file before committing
git diff --cached --stat
```

## What the review will read from `backend/`
| Item | Typical location |
|---|---|
| Framework (FastAPI / Flask / Django / …) | imports in the entry module, dependency file |
| Python version | `Dockerfile` `FROM`, `.python-version`, `pyproject.toml` `requires-python`, `runtime.txt` |
| Dependencies | `requirements*.txt`, `pyproject.toml` + lock (`poetry.lock`, `uv.lock`), `Pipfile` |
| Startup command and port | `Dockerfile` `CMD`/`ENTRYPOINT`/`EXPOSE`, `Procfile`, `gunicorn.conf.py`, `__main__` block |
| Bind address | must be `0.0.0.0` inside the container |
| Health endpoint | route such as `/health` returning 200 without external calls |
| CORS | `CORSMiddleware` / `flask-cors` / `django-cors-headers` config and the env var it reads |
| Env vars and secrets | `os.environ` / `os.getenv` / settings classes / `.env.example` |
| Outbound calls | `requests` / `httpx` / `boto3` usage (decides NAT need and task-role permissions) |
| Data files loaded at start | sizes decide `task_memory` |
| Logging | make sure request bodies / customer fields are not logged |

## What gets filled in after the review
`terraform/environments/dev/terraform.tfvars`: `container_port`, `health_check_path`,
`app_environment` (CORS origins under the right variable name), `app_secrets` (ARNs only),
`task_memory` if needed, `task_role_policy_json` only if the app calls AWS APIs.
The existing Dockerfile is reviewed and only changed where needed (non-root user, `0.0.0.0`,
pinned base image); if there is none, one is written to match the app.
