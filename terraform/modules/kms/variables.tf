variable "name_prefix" {
  description = "Org/env/region prefix for resource names and key aliases."
  type        = string
}

variable "keys" {
  description = <<-EOT
    Map of logical key name => settings. One customer-managed CMK per data domain so blast
    radius and key policies are isolated (e.g. "s3-data", "ebs", "rds", "logs", "eks-secrets").
      description : human description.
      service     : AWS service principal allowed to use the key via grants (e.g. "s3.amazonaws.com").
  EOT
  type = map(object({
    description = string
    service     = optional(string)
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
}

variable "key_administrator_arns" {
  description = "IAM principals allowed to ADMINISTER the keys (separate from users — least privilege)."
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
