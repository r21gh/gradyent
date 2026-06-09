################################################################################
# global/tgw-peering - cross-region Transit Gateway peering (eu-west-1 <-> eu-central-1).
#
# Carries cross-region management/replication traffic and becomes part of the data path
# during regional DR. Requester runs in primary; accepter runs in DR (aliased provider).
# Static cross-region routes are added so each region can reach the other's supernet.
################################################################################

terraform {
  required_version = ">= 1.10.0"
  required_providers {
    aws = { source = "hashicorp/aws", version = "~> 5.40" }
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

variable "deploy_role_arn" {
  type = string
}

provider "aws" {
  alias  = "primary"
  region = "eu-west-1"
  assume_role { role_arn = var.deploy_role_arn }
  default_tags { tags = { Environment = "prod", ManagedBy = "terraform", Stack = "global-tgw-peering" } }
}

provider "aws" {
  alias  = "dr"
  region = "eu-central-1"
  assume_role { role_arn = var.deploy_role_arn }
  default_tags { tags = { Environment = "prod", ManagedBy = "terraform", Stack = "global-tgw-peering" } }
}

data "terraform_remote_state" "primary" {
  backend = "s3"
  config  = { bucket = "gradyent-tfstate-prod", key = "network/prod-primary/terraform.tfstate", region = "eu-west-1" }
}

data "terraform_remote_state" "dr" {
  backend = "s3"
  config  = { bucket = "gradyent-tfstate-prod", key = "network/prod-dr/terraform.tfstate", region = "eu-west-1" }
}

# Requester (primary region).
resource "aws_ec2_transit_gateway_peering_attachment" "this" {
  provider                = aws.primary
  transit_gateway_id      = data.terraform_remote_state.primary.outputs.transit_gateway_id
  peer_transit_gateway_id = data.terraform_remote_state.dr.outputs.transit_gateway_id
  peer_region             = "eu-central-1"
  tags                    = { Name = "gradyent-prod-tgw-peering-euw1-euc1" }
}

# Accepter (DR region).
resource "aws_ec2_transit_gateway_peering_attachment_accepter" "this" {
  provider                      = aws.dr
  transit_gateway_attachment_id = aws_ec2_transit_gateway_peering_attachment.this.id
  tags                          = { Name = "gradyent-prod-tgw-peering-accept" }
}

# Cross-region static routes: primary "spokes" RT -> DR supernet via the peering attachment.
resource "aws_ec2_transit_gateway_route" "primary_to_dr" {
  provider                       = aws.primary
  destination_cidr_block         = "10.20.0.0/14"
  transit_gateway_route_table_id = data.terraform_remote_state.primary.outputs.tgw_route_table_ids["spokes"]
  transit_gateway_attachment_id  = aws_ec2_transit_gateway_peering_attachment_accepter.this.transit_gateway_attachment_id
}

# Note: the symmetric DR->primary route is added in the DR stack's TGW route table the same way
# (omitted here to avoid a cross-stack write into DR's "spokes" table - keep each RT owned by one stack).
