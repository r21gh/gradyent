provider "aws" {
  region = local.state_region # where the physical DX connection lives

  assume_role {
    role_arn = var.deploy_role_arn
  }

  default_tags {
    tags = {
      Environment = local.environment
      ManagedBy   = "terraform"
      Stack       = local.stack
    }
  }
}
