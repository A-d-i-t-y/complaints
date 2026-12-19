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

variable "github_sub" {
  type        = string
  description = "OIDC subject claim GitHub sends for pushes to main (includes owner and repo IDs)"
  default     = "repo:A-d-i-t-y@167619811/complaints@1500314072:ref:refs/heads/main"
}