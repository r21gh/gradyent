# Network Firewall in the inspection VPC (egress allow-list, logs to the KMS-encrypted group).
module "firewall" {
  source          = "../firewall"
  name_prefix     = var.name_prefix
  vpc_id          = module.vpcs["inspection"].vpc_id
  subnet_ids      = module.vpcs["inspection"].subnet_ids_by_tier["firewall"]
  home_net_cidrs  = concat(local.spoke_cidrs, [var.onprem_cidr])
  log_kms_key_arn = module.kms.key_arns["logs"]
  tags            = local.tags
}
