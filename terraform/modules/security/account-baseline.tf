# Account-global controls. These belong to the account, not a region, so they are managed in
# exactly one place (the primary region, manage_account_baseline = true).

# Block public access for every bucket in the account, regardless of per-bucket settings.
resource "aws_s3_account_public_access_block" "this" {
  count                   = var.manage_account_baseline ? 1 : 0
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

# A sensible IAM password policy for any console users / break-glass accounts.
resource "aws_iam_account_password_policy" "this" {
  count                          = var.manage_account_baseline ? 1 : 0
  minimum_password_length        = 14
  require_lowercase_characters   = true
  require_uppercase_characters   = true
  require_numbers                = true
  require_symbols                = true
  allow_users_to_change_password = true
  max_password_age               = 90
  password_reuse_prevention      = 24
}
