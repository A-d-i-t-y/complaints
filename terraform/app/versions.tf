terraform {
  required_version = ">= 1.11"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = ">= 5.81"
    }
    random = {
      source  = "hashicorp/random"
      version = ">= 3.6"
    }
  }

  backend "s3" {
    bucket       = "hostel-tfstate-752388616773"
    key          = "app/terraform.tfstate"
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
      stack      = "app"
    }
  }
}

# Read outputs of the base stack (VPC, subnets, ECR urls)
data "terraform_remote_state" "base" {
  backend = "s3"

  config = {
    bucket = "hostel-tfstate-752388616773"
    key    = "base/terraform.tfstate"
    region = "ap-south-1"
  }
}

locals {
  vpc_id             = data.terraform_remote_state.base.outputs.vpc_id
  public_subnet_ids  = data.terraform_remote_state.base.outputs.public_subnet_ids
  private_subnet_ids = data.terraform_remote_state.base.outputs.private_subnet_ids
  ecr_urls           = data.terraform_remote_state.base.outputs.ecr_repository_urls
}
