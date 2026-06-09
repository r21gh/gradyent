# Naming and addressing for this stack, in one place (mirrors prod-primary).
locals {
  org         = "gradyent"
  environment = "prod"
  stack       = "prod-dr"

  # Short region code used in resource names: eu-central-1 -> euc1.
  region_short = {
    "eu-west-1"    = "euw1"
    "eu-central-1" = "euc1"
  }[var.region]

  # e.g. gradyent-prod-euc1
  name_prefix = "${local.org}-${local.environment}-${local.region_short}"

  # BGP and addressing for the DR region (non-overlapping with primary).
  tgw_asn         = 64514
  region_supernet = "10.20.0.0/14"
  onprem_cidr     = "10.0.0.0/16"
  vpc_cidrs = {
    workload   = "10.20.0.0/16"
    inspection = "10.21.0.0/16"
    shared     = "10.22.0.0/16"
  }

  common_tags = {
    Stack     = local.stack
    DataClass = "sensitive"
  }
}
