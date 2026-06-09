# Remote state - S3 with native state locking (use_lockfile, TF >= 1.10) + SSE-KMS.
# Bootstrap the bucket/key out-of-band; values shown are placeholders (see docs/assumptions.md).
terraform {
  backend "s3" {
    bucket       = "gradyent-tfstate-prod"
    key          = "network/prod-primary/terraform.tfstate"
    region       = "eu-west-1"
    encrypt      = true
    kms_key_id   = "alias/gradyent-tfstate"
    use_lockfile = true
  }
}
