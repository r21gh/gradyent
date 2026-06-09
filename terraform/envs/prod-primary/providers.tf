terraform {
  required_version = ">= 1.10.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.40"
    }
  }
}

provider "aws" {
  region = var.region

  # Assume a deploy role in the target account (least-privilege CI principal).
  assume_role {
    role_arn = var.deploy_role_arn
  }

  default_tags {
    tags = {
      Environment = "prod"
      ManagedBy   = "terraform"
      Stack       = "prod-primary"
      Owner       = "platform-network"
    }
  }
}
