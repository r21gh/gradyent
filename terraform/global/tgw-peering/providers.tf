# Two providers: one per region. The peering requester runs in primary, the accepter in DR.
provider "aws" {
  alias  = "primary"
  region = local.primary_region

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

provider "aws" {
  alias  = "dr"
  region = local.dr_region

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
