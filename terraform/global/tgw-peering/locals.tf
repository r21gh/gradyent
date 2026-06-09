locals {
  org         = "gradyent"
  environment = "prod"
  stack       = "global-tgw-peering"
  name_prefix = "${local.org}-${local.environment}"

  primary_region = "eu-west-1"
  dr_region      = "eu-central-1"

  # The DR region's supernet, reachable from primary over the peering attachment.
  dr_supernet = "10.20.0.0/14"

  state_bucket = "gradyent-tfstate-prod"
  state_region = "eu-west-1"
}
