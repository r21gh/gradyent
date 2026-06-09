# prod-primary (eu-west-1), the active region. It runs the full fabric plus the on-prem
# VPN failover. The Direct Connect Gateway is global (terraform/global/dx-gateway) and
# associates to this region's Transit Gateway.

module "region" {
  source = "../../modules/region"

  name_prefix = local.name_prefix
  region      = var.region
  azs         = var.azs
  tgw_asn     = local.tgw_asn

  vpc_cidrs       = local.vpc_cidrs
  region_supernet = local.region_supernet
  onprem_cidr     = local.onprem_cidr

  dx_connection_id  = var.dx_connection_id
  customer_gateways = var.customer_gateways

  # Primary region owns the account-global security controls.
  manage_account_baseline = true

  key_administrator_arns = var.key_administrator_arns
  key_user_arns          = var.key_user_arns
  alarm_subscriptions    = var.alarm_subscriptions

  tags = local.common_tags
}

# EKS workload cluster (skeleton), wired to the workload subnets and the secrets CMK.
module "eks" {
  source              = "../../modules/eks"
  name_prefix         = local.name_prefix
  private_subnet_ids  = module.region.workload_private_subnet_ids
  secrets_kms_key_arn = module.region.kms_key_arns["eks-secrets"]
  tags                = local.common_tags
}
