variable "name_prefix" {
  description = "Org/env/region prefix for resource names."
  type        = string
}

variable "region" {
  description = "AWS region this stack runs in (used to build Security Hub standard ARNs)."
  type        = string
}

variable "ebs_default_kms_key_arn" {
  description = "KMS CMK ARN used as the account/region default for EBS encryption."
  type        = string
}

variable "manage_account_baseline" {
  description = <<-EOT
    Set true in exactly ONE region (the primary) to manage account-global controls:
    CloudTrail (multi-region), the S3 account-level public access block, and the IAM
    account password policy. Leave false elsewhere so they are not fought over.
  EOT
  type        = bool
  default     = false
}

variable "config_managed_rules" {
  description = "AWS Config managed rule source identifiers to enable."
  type        = list(string)
  default = [
    "VPC_FLOW_LOGS_ENABLED",
    "ENCRYPTED_VOLUMES",
    "S3_BUCKET_PUBLIC_READ_PROHIBITED",
    "IAM_PASSWORD_POLICY",
    "CLOUD_TRAIL_ENABLED",
  ]
}

variable "log_retention_days" {
  description = "Retention for audit log objects in S3 before expiry (after transition to Glacier)."
  type        = number
  default     = 365
}

variable "tags" {
  description = "Tags merged onto every resource."
  type        = map(string)
  default     = {}
}
