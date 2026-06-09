variable "region" {
  type    = string
  default = "eu-west-1"
}

variable "deploy_role_arn" {
  description = "IAM role ARN Terraform assumes to deploy this stack."
  type        = string
}

variable "azs" {
  type    = list(string)
  default = ["eu-west-1a", "eu-west-1b", "eu-west-1c"]
}

variable "dx_connection_id" {
  description = "Physical Direct Connect connection ID (dxcon-...) terminating in eu-west-1."
  type        = string
}

variable "customer_gateways" {
  description = "On-prem VPN endpoints (>=2). See modules/vpn for field docs. PSKs come from Secrets Manager."
  type = map(object({
    ip_address             = string
    bgp_asn                = number
    tunnel1_inside_cidr    = string
    tunnel2_inside_cidr    = string
    tunnel1_psk_secret_arn = optional(string)
    tunnel2_psk_secret_arn = optional(string)
  }))
}

variable "key_administrator_arns" {
  type    = list(string)
  default = []
}

variable "key_user_arns" {
  type    = list(string)
  default = []
}

variable "alarm_subscriptions" {
  type    = map(string)
  default = {}
}
