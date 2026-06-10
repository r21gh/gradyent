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

  # AWS prefixes advertised to on-prem per region. We advertise the explicit /16 VPC CIDRs
  # rather than a /14 summary, because the primary VPCs (10.10/11/12) do not fall inside one
  # aligned /14 block. All of these are valid network addresses.
  region_prefixes = {
    euw1 = ["10.10.0.0/16", "10.11.0.0/16", "10.12.0.0/16"]
    euc1 = ["10.20.0.0/16", "10.21.0.0/16", "10.22.0.0/16"]
  }

  common_tags = { Stack = local.stack }
}
