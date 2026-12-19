resource "aws_ssm_parameter" "database_url" {
  name  = "/${var.name_prefix}/DATABASE_URL"
  type  = "SecureString"
  value = "postgresql://${aws_db_instance.this.username}:${var.db_password}@${aws_db_instance.this.address}:5432/${aws_db_instance.this.db_name}?sslmode=no-verify"
}