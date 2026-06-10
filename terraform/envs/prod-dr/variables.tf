variable "region" {
  description = "AWS region for the DR stack."
  type        = string
  default     = "eu-central-1"
}

variable "deploy_role_arn" {
  description = "IAM role ARN Terraform assumes to deploy this stack."
  type        = string
}

variable "azs" {
  description = "Availability Zones to spread subnets across."
  type        = list(string)
  default     = ["eu-central-1a", "eu-central-1b", "eu-central-1c"]
}

variable "customer_gateways" {
  description = "On-prem VPN endpoints terminating in DR (>=2), or {} to reach DR over DX only."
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

variable "key_administrator_arns" {
  description = "IAM principals allowed to administer the KMS keys."
  type        = list(string)
  default     = []
}

variable "key_user_arns" {
  description = "IAM principals allowed to use the KMS keys (e.g. the ML pipeline role)."
  type        = list(string)
  default     = []
}

variable "alarm_subscriptions" {
  description = "SNS alarm subscriptions, e.g. { email = \"netops@gradyent.com\" }."
  type        = map(string)
  default     = {}
}
