output "state_bucket_name" {
  description = "Put this in environments/<env>/backend.hcl as `bucket`."
  value       = aws_s3_bucket.state.id
}

output "state_bucket_region" {
  value = var.aws_region
}
