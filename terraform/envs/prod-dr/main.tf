################################################################################
# prod-dr (eu-central-1) - WARM STANDBY region.
# Full network fabric is always on (so DR is a promotion, not a build). On-prem reaches
# this region over the SAME Direct Connect (DX Gateway associates to both TGWs) plus the
# optional regional VPN backup. EKS runs at minimum scale until a DR event.
#
# DX ConnectionState is alarmed in the primary stack (the connection lives there), so
# dx_connection_id is null here - DR composite alarms cover the VPN paths.
################################################################################

locals {
  name_prefix = "gradyent-prod-euc1"
}

module "region" {
  source = "../../modules/region"

  name_prefix = local.name_prefix
  region      = var.region
  azs         = var.azs
  tgw_asn     = 64514

  vpc_cidrs = {
    workload   = "10.20.0.0/16"
    inspection = "10.21.0.0/16"
    shared     = "10.22.0.0/16"
  }
  region_supernet = "10.20.0.0/14"
  onprem_cidr     = "10.0.0.0/16"

  dx_connection_id  = null
  customer_gateways = var.customer_gateways

  key_administrator_arns = var.key_administrator_arns
  key_user_arns          = var.key_user_arns
  alarm_subscriptions    = var.alarm_subscriptions

  tags = { Stack = "prod-dr" }
}

# Warm-standby EKS - same module, scaled to minimum nodes (node sizing is a TODO in the skeleton).
module "eks" {
  source              = "../../modules/eks"
  name_prefix         = local.name_prefix
  private_subnet_ids  = module.region.workload_private_subnet_ids
  secrets_kms_key_arn = module.region.kms_key_arns["eks-secrets"]
  tags                = { Stack = "prod-dr" }
}
