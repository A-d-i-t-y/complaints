output "ecr_api_url" {
  value = aws_ecr_repository.api.repository_url
}

output "ecr_web_url" {
  value = aws_ecr_repository.web.repository_url
}

output "db_endpoint" {
  value = aws_db_instance.this.address
}

output "database_url_parameter" {
  value = aws_ssm_parameter.database_url.name
}

output "app_url" {
  value = "http://${aws_lb.this.dns_name}"
}