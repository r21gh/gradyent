variable "name_prefix" {
  description = "Org/env/region prefix for resource names and key aliases."
  type        = string
}

variable "keys" {
  description = <<-EOT
    One customer-managed CMK per data domain, so blast radius and key policies stay isolated
    (for example "s3-data", "ebs", "rds", "logs", "eks-secrets").

    Each entry:
      description     : what the key protects.
      grant_services  : AWS resource services that use the key through KMS grants
                        (s3, ebs/ec2, rds, eks). These set GrantIsForAWSResource = true.
      policy_services : services that need usage permission directly in the key policy
                        rather than via a grant (CloudWatch Logs, VPC flow-log delivery).
  EOT
  type = map(object({
    description     = string
    grant_services  = optional(list(string), [])
    policy_services = optional(list(string), [])
  }))
}

variable "rotation_enabled" {
  description = "Enable automatic annual key rotation (recommended on)."
  type        = bool
  default     = true
}

variable "deletion_window_in_days" {
  description = "Waiting period before a scheduled key deletion completes."
  type        = number
  default     = 30

  validation {
    condition     = var.deletion_window_in_days >= 7 && var.deletion_window_in_days <= 30
    error_message = "deletion_window_in_days must be between 7 and 30 (KMS limit)."
  }
}

variable "key_administrator_arns" {
  description = "IAM principals allowed to ADMINISTER the keys (kept separate from users)."
  type        = list(string)
  default     = []
}

variable "key_user_arns" {
  description = "IAM principals allowed to USE the keys for encrypt/decrypt."
  type        = list(string)
  default     = []
}

variable "tags" {
  description = "Tags merged onto every resource."
  type        = map(string)
  default     = {}
}
