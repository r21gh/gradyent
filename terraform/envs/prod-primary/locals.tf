# Naming and addressing for this stack, in one place. The module calls below then read as
# intent ("the workload VPC") rather than a wall of literals.
locals {
  org         = "gradyent"
  environment = "prod"
  stack       = "prod-primary"

  # Short region code used in resource names: eu-west-1 -> euw1.
  region_short = {
    "eu-west-1"    = "euw1"
    "eu-central-1" = "euc1"
  }[var.region]

  # e.g. gradyent-prod-euw1
  name_prefix = "${local.org}-${local.environment}-${local.region_short}"

  # BGP and addressing for this region (see docs/assumptions.md for the full plan).
  tgw_asn         = 64513
  region_supernet = "10.10.0.0/14"
  onprem_cidr     = "10.0.0.0/16"
  vpc_cidrs = {
    workload   = "10.10.0.0/16"
    inspection = "10.11.0.0/16"
    shared     = "10.12.0.0/16"
  }

  # Tags added on top of the provider's default_tags.
  common_tags = {
    Stack     = local.stack
    DataClass = "sensitive"
  }
}
