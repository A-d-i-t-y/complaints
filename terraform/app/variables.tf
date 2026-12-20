variable "region" {
  type    = string
  default = "ap-south-1"
}

variable "project" {
  type    = string
  default = "hostel"
}

variable "image_tag" {
  type        = string
  description = "Full git commit SHA of an image already pushed to ECR by CI"
}

variable "allowed_cidr" {
  type        = string
  description = "Your public IP as a /32 CIDR, for example 1.2.3.4/32"
}

variable "desired_count" {
  type    = number
  default = 1
}
