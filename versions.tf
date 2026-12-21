terraform {
  required_version = ">= 1.5.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }

  # No backend is configured on purpose: this project is validated locally
  # (fmt / validate / static tests) and is NOT deployed by default.
  # Before any real apply, add a remote backend (S3 + DynamoDB lock) and
  # review the plan and cost estimate with the account owner.
}

provider "aws" {
  region = var.aws_region

  default_tags {
    tags = {
      Project     = var.project_name
      Environment = var.environment
      ManagedBy   = "terraform"
      Owner       = "lai-alicia"
    }
  }
}

locals {
  name_prefix = "${var.project_name}-${var.environment}"
}
