# The three spoke VPCs, built from one module call driven by local.spoke_vpcs.
# workload is fully private; inspection holds the firewall; shared holds the endpoints.
module "vpcs" {
  source   = "../networking"
  for_each = local.spoke_vpcs

  name         = local.vpc_display_name[each.key]
  name_prefix  = var.name_prefix
  cidr_block   = each.value.cidr
  azs          = var.azs
  subnet_tiers = each.value.tiers
  tags         = local.tags
}
