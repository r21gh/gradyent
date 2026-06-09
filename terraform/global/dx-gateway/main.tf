################################################################################
# global/dx-gateway - region-independent Direct Connect Gateway.
#
# One DX Gateway + transit VIF on the physical circuit, associated to BOTH regional TGWs so
# on-prem reaches either region over the same DX. TGW IDs are read from the env states via
# remote state (no manual copy/paste of IDs).
#
# Provider region = where the physical DX connection (dxcon-...) lives (eu-west-1 here).
################################################################################

terraform {
  required_version = ">= 1.10.0"
  required_providers {
    aws = { source = "hashicorp/aws", version = "~> 5.40" }
  }

  backend "s3" {
    bucket       = "gradyent-tfstate-prod"
    key          = "network/global-dx/terraform.tfstate"
    region       = "eu-west-1"
    encrypt      = true
    kms_key_id   = "alias/gradyent-tfstate"
    use_lockfile = true
  }
}

provider "aws" {
  region = "eu-west-1"
  assume_role {
    role_arn = var.deploy_role_arn
  }
  default_tags {
    tags = { Environment = "prod", ManagedBy = "terraform", Stack = "global-dx" }
  }
}

variable "deploy_role_arn" {
  type = string
}
variable "dx_connection_id" {
  description = "Physical DX connection ID (dxcon-...)."
  type        = string
}
variable "onprem_bgp_asn" {
  type    = number
  default = 65000
}
variable "transit_vif_bgp_auth_key" {
  type      = string
  default   = null
  sensitive = true
}

# Pull TGW IDs from the two region stacks.
data "terraform_remote_state" "primary" {
  backend = "s3"
  config = {
    bucket = "gradyent-tfstate-prod"
    key    = "network/prod-primary/terraform.tfstate"
    region = "eu-west-1"
  }
}

data "terraform_remote_state" "dr" {
  backend = "s3"
  config = {
    bucket = "gradyent-tfstate-prod"
    key    = "network/prod-dr/terraform.tfstate"
    region = "eu-west-1"
  }
}

module "dx" {
  source                   = "../../modules/dx"
  name_prefix              = "gradyent-prod"
  dx_gateway_asn           = 64512
  dx_connection_id         = var.dx_connection_id
  transit_vif_bgp_asn      = var.onprem_bgp_asn
  transit_vif_bgp_auth_key = var.transit_vif_bgp_auth_key

  tgw_associations = {
    euw1 = {
      transit_gateway_id = data.terraform_remote_state.primary.outputs.transit_gateway_id
      allowed_prefixes   = ["10.10.0.0/14"] # primary region supernet advertised to on-prem
    }
    euc1 = {
      transit_gateway_id = data.terraform_remote_state.dr.outputs.transit_gateway_id
      allowed_prefixes   = ["10.20.0.0/14"] # DR region supernet
    }
  }
  tags = { Stack = "global-dx" }
}

output "dx_gateway_id" {
  value = module.dx.dx_gateway_id
}
output "transit_vif_id" {
  value = module.dx.transit_vif_id
}
