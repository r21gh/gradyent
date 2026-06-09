# Read the regional TGW IDs from the env states, rather than copy/pasting IDs.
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
