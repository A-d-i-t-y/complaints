variable "region" {
  type    = string
  default = "ap-south-1"
}

variable "project" {
  type    = string
  default = "hostel"
}

variable "github_repo" {
  type        = string
  description = "owner/repo allowed to assume the CI role"
  default     = "A-d-i-t-y/complaints"
}
