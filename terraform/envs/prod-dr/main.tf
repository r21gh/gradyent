# prod-dr (eu-central-1), the warm-standby region. The network fabric is always on, so DR
# is a promotion rather than a build. On-prem reaches this region over the same Direct
# Connect (the DX Gateway associates to both TGWs) plus the optional regional VPN backup.
# EKS runs at minimum scale until a DR event.
#
# Direct Connect ConnectionState is alarmed in the primary stack, where the connection
# lives, so dx_connection_id is null here and the DR composite alarms cover the VPN paths.

module "region" {
  source = "../../modules/region"

  name_prefix = local.name_prefix
  region      = var.region
  azs         = var.azs
  tgw_asn     = local.tgw_asn

  vpc_cidrs       = local.vpc_cidrs
  region_supernet = local.region_supernet
  onprem_cidr     = local.onprem_cidr

  dx_connection_id  = null
  customer_gateways = var.customer_gateways

  key_administrator_arns = var.key_administrator_arns
  key_user_arns          = var.key_user_arns
  alarm_subscriptions    = var.alarm_subscriptions

  tags = local.common_tags
}

# Warm-standby EKS: same module, scaled to minimum nodes (node sizing is a TODO in the skeleton).
module "eks" {
  source              = "../../modules/eks"
  name_prefix         = local.name_prefix
  private_subnet_ids  = module.region.workload_private_subnet_ids
  secrets_kms_key_arn = module.region.kms_key_arns["eks-secrets"]
  tags                = local.common_tags
}
