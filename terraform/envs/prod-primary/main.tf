################################################################################
# prod-primary (eu-west-1) - ACTIVE region.
# Full fabric + on-prem VPN failover terminating here. DX Gateway is global
# (terraform/global/dx-gateway) and associates to this region's TGW.
################################################################################

locals {
  name_prefix = "gradyent-prod-euw1"
}

module "region" {
  source = "../../modules/region"

  name_prefix = local.name_prefix
  region      = var.region
  azs         = var.azs
  tgw_asn     = 64513

  vpc_cidrs = {
    workload   = "10.10.0.0/16"
    inspection = "10.11.0.0/16"
    shared     = "10.12.0.0/16"
  }
  region_supernet = "10.10.0.0/14"
  onprem_cidr     = "10.0.0.0/16"

  dx_connection_id  = var.dx_connection_id
  customer_gateways = var.customer_gateways

  key_administrator_arns = var.key_administrator_arns
  key_user_arns          = var.key_user_arns
  alarm_subscriptions    = var.alarm_subscriptions

  tags = { Stack = "prod-primary" }
}

# EKS workload cluster (skeleton) - wired to workload-tier subnets + secrets CMK.
module "eks" {
  source              = "../../modules/eks"
  name_prefix         = local.name_prefix
  private_subnet_ids  = module.region.workload_private_subnet_ids
  secrets_kms_key_arn = module.region.kms_key_arns["eks-secrets"]
  tags                = { Stack = "prod-primary" }
}
