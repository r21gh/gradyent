locals {
  org         = "gradyent"
  environment = "prod"
  stack       = "global-dx"

  # gradyent-prod
  name_prefix    = "${local.org}-${local.environment}"
  dx_gateway_asn = 64512

  # Remote-state location of the two region stacks (their TGW IDs are read from here).
  state_bucket = "gradyent-tfstate-prod"
  state_region = "eu-west-1"

  # AWS supernet advertised to on-prem per region.
  region_supernets = {
    euw1 = "10.10.0.0/14"
    euc1 = "10.20.0.0/14"
  }

  common_tags = { Stack = local.stack }
}
