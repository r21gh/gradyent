# Health-checked DNS failover for the application endpoint. Primary is eu-west-1; when the
# health check fails, traffic shifts to eu-central-1 (DR). This is the app-traffic failover
# layer. The network/connectivity failover is handled by BGP (see docs/design.md).
terraform {
  required_version = ">= 1.10.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.40"
    }
  }

  backend "s3" {
    bucket       = "gradyent-tfstate-prod"
    key          = "network/global-route53/terraform.tfstate"
    region       = "eu-west-1"
    encrypt      = true
    kms_key_id   = "alias/gradyent-tfstate"
    use_lockfile = true
  }
}
