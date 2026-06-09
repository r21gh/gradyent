variable "name_prefix" {
  description = "Org/env/region prefix, e.g. \"gradyent-prod-euw1\"."
  type        = string
}

variable "region" {
  description = "AWS region for this stack."
  type        = string
}

variable "azs" {
  description = "AZs to spread subnets across (3 recommended)."
  type        = list(string)
}

variable "tgw_asn" {
  description = "Amazon-side ASN for this region's Transit Gateway."
  type        = number
}

variable "vpc_cidrs" {
  description = "CIDRs for the three spoke VPCs in this region."
  type = object({
    workload   = string
    inspection = string
    shared     = string
  })
}

variable "region_supernet" {
  description = "Supernet covering all VPCs in this region (e.g. 10.10.0.0/14) - used for endpoint SG + firewall HOME_NET."
  type        = string
}

variable "onprem_cidr" {
  description = "On-prem CIDR - part of firewall HOME_NET."
  type        = string
}

variable "key_administrator_arns" {
  description = "IAM principals that administer KMS keys."
  type        = list(string)
  default     = []
}

variable "key_user_arns" {
  description = "IAM principals that use KMS keys."
  type        = list(string)
  default     = []
}

variable "dx_connection_id" {
  description = "DX connection ID to alarm on in this region (null in DR if DX terminates only in primary)."
  type        = string
  default     = null
}

variable "manage_account_baseline" {
  description = "Set true in the primary region only, to own the account-global security controls (CloudTrail, S3 account public access block, IAM password policy)."
  type        = bool
  default     = false
}

variable "customer_gateways" {
  description = <<-EOT
    On-prem VPN endpoints terminating in THIS region (>=2 for device redundancy, or {} to skip
    VPN in this region). Shape matches modules/vpn - see that module for field docs.
  EOT
  type = map(object({
    ip_address             = string
    bgp_asn                = number
    tunnel1_inside_cidr    = string
    tunnel2_inside_cidr    = string
    tunnel1_psk_secret_arn = optional(string)
    tunnel2_psk_secret_arn = optional(string)
  }))
  default = {}
}

variable "alarm_subscriptions" {
  description = "SNS alarm subscriptions, e.g. { email = \"netops@gradyent.com\" }."
  type        = map(string)
  default     = {}
}

variable "tags" {
  description = "Base tags."
  type        = map(string)
  default     = {}
}
