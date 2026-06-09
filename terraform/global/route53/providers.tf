provider "aws" {
  region = "eu-west-1"

  assume_role {
    role_arn = var.deploy_role_arn
  }

  default_tags {
    tags = {
      Environment = "prod"
      ManagedBy   = "terraform"
      Stack       = local.stack
    }
  }
}
