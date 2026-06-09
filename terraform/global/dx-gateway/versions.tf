# Region-independent Direct Connect Gateway. One DX Gateway and transit VIF on the physical
# circuit, associated to both regional Transit Gateways so on-prem reaches either region over
# the same Direct Connect. The provider runs in the region where the dxcon connection lives.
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
    key          = "network/global-dx/terraform.tfstate"
    region       = "eu-west-1"
    encrypt      = true
    kms_key_id   = "alias/gradyent-tfstate"
    use_lockfile = true
  }
}
