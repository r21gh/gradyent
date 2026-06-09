# Remote state - S3 with native locking + SSE-KMS. Placeholders; bootstrap out-of-band.
terraform {
  backend "s3" {
    bucket       = "gradyent-tfstate-prod"
    key          = "network/prod-dr/terraform.tfstate"
    region       = "eu-west-1" # state bucket is single-region; the stack itself is eu-central-1
    encrypt      = true
    kms_key_id   = "alias/gradyent-tfstate"
    use_lockfile = true
  }
}
