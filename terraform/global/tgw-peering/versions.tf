# Cross-region Transit Gateway peering (eu-west-1 <-> eu-central-1). It carries cross-region
# management and replication traffic and becomes part of the data path during regional DR.
# The requester runs in the primary region and the accepter in DR (aliased providers).
terraform {
  required_version = ">= 1.10.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.40"
    }
  }

  backend "s3" {
    bucket       = "gradyent-tfstate-prod"
    key          = "network/global-tgw-peering/terraform.tfstate"
    region       = "eu-west-1"
    encrypt      = true
    kms_key_id   = "alias/gradyent-tfstate"
    use_lockfile = true
  }
}
