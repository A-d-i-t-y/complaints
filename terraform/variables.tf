variable "region" {
  type    = string
  default = "ap-south-1"
}

variable "name_prefix" {
  type        = string
  description = "Prefix for all resource names"
  default     = "hostel-tf"
}

variable "allowed_cidr" {
  type        = string
  description = "CIDR allowed to reach the ALB, for example 1.2.3.4/32"
}

variable "db_password" {
  type        = string
  description = "RDS master password"
  sensitive   = true

  validation {
    condition     = length(var.db_password) >= 8 && can(regex("^[A-Za-z0-9]+$", var.db_password))
    error_message = "Use at least 8 characters, letters and numbers only."
  }
}


variable "image_tag" {
  type    = string
  default = "1.0"
}

variable "desired_count" {
  type    = number
  default = 1
}