# Offline plan tests: no AWS credentials or API calls (mocked provider).
# Run from terraform/environments/dev:  terraform init -backend=false && terraform test

mock_provider "aws" {
  mock_data "aws_caller_identity" {
    defaults = { account_id = "111111111111" }
  }
  mock_data "aws_region" {
    defaults = { region = "us-east-1", name = "us-east-1" }
  }
  mock_data "aws_partition" {
    defaults = { partition = "aws" }
  }
  mock_data "aws_iam_policy_document" {
    defaults = { json = "{\"Version\":\"2012-10-17\",\"Statement\":[]}" }
  }
  mock_resource "aws_acm_certificate" {
    defaults = {
      arn = "arn:aws:acm:us-east-1:111111111111:certificate/test"
      domain_validation_options = [{
        domain_name           = "fiza-api-dev.example.com"
        resource_record_name  = "_x.fiza-api-dev.example.com."
        resource_record_type  = "CNAME"
        resource_record_value = "_y.acm-validations.aws."
      }]
    }
  }
}

variables {
  aws_region          = "us-east-1"
  allowed_account_ids = ["111111111111"]
  azs                 = ["us-east-1a", "us-east-1b"]
  image_tag           = "abc12345-20261215T000000Z"
  container_port      = 8000 # test value only; the real port comes from the backend code
  health_check_path   = "/health"
}

run "dev_defaults_http_only_single_nat" {
  command = plan

  assert {
    condition     = length(module.networking.nat_public_ips) == 1
    error_message = "Dev should use exactly one NAT gateway by default."
  }
  assert {
    condition     = length(module.networking.private_subnet_ids) == 2 && length(module.networking.public_subnet_ids) == 2
    error_message = "Expected 2 public + 2 private subnets."
  }
  assert {
    condition     = module.alb.https_enabled == false
    error_message = "HTTPS must be off when no domain/certificate is given."
  }
  assert {
    condition     = length(module.alb.listener_arns) == 1
    error_message = "Only the HTTP listener should exist without HTTPS."
  }
  assert {
    condition     = startswith(output.app_url, "http://")
    error_message = "app_url should be http:// without HTTPS."
  }
}

run "https_with_route53_domain" {
  command = plan

  variables {
    domain_name     = "fiza-api-dev.example.com"
    route53_zone_id = "Z0000000000000000TEST"
  }

  assert {
    condition     = module.alb.https_enabled
    error_message = "HTTPS should be enabled with domain + zone."
  }
  assert {
    condition     = output.app_url == "https://fiza-api-dev.example.com"
    error_message = "app_url should use the custom domain over https."
  }
}

run "https_with_existing_certificate" {
  command = plan

  variables {
    certificate_arn = "arn:aws:acm:us-east-1:111111111111:certificate/existing"
  }

  assert {
    condition     = module.alb.https_enabled
    error_message = "HTTPS should be enabled with an existing certificate ARN."
  }
}

run "prod_style_nat_per_az" {
  command = plan

  variables {
    nat_gateway_mode = "per_az"
  }

  assert {
    condition     = length(module.networking.nat_public_ips) == 2
    error_message = "per_az should create one NAT per AZ."
  }
}

run "no_nat" {
  command = plan

  variables {
    nat_gateway_mode = "none"
  }

  assert {
    condition     = length(module.networking.nat_public_ips) == 0
    error_message = "none should create no NAT gateway."
  }
}

run "rejects_latest_tag" {
  command = plan

  variables {
    image_tag = "latest"
  }

  expect_failures = [var.image_tag]
}

run "rejects_bad_nat_mode" {
  command = plan

  variables {
    nat_gateway_mode = "two"
  }

  expect_failures = [var.nat_gateway_mode]
}
