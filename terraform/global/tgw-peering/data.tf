# TGW IDs and route-table IDs come from the two region stacks.
data "terraform_remote_state" "primary" {
  backend = "s3"
  config = {
    bucket = local.state_bucket
    key    = "network/prod-primary/terraform.tfstate"
    region = local.state_region
  }
}

data "terraform_remote_state" "dr" {
  backend = "s3"
  config = {
    bucket = local.state_bucket
    key    = "network/prod-dr/terraform.tfstate"
    region = local.state_region
  }
}
