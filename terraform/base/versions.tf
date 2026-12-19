terraform {
  required_version = ">= 1.11"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = ">= 5.81"
    }
  }

  backend "s3" {
    bucket       = "hostel-tfstate-752388616773"
    key          = "base/terraform.tfstate"
    region       = "ap-south-1"
    encrypt      = true
    use_lockfile = true
  }
}

provider "aws" {
  region = var.region

  default_tags {
    tags = {
      project    = "hostel-complaints"
      managed_by = "terraform"
    }
  }
}
