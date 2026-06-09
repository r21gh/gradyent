variable "deploy_role_arn" {
  description = "IAM role ARN Terraform assumes to deploy this stack."
  type        = string
}

variable "dx_connection_id" {
  description = "Physical Direct Connect connection ID (dxcon-...)."
  type        = string
}

variable "onprem_bgp_asn" {
  description = "On-prem BGP ASN peering over the transit VIF."
  type        = number
  default     = 65000
}

variable "transit_vif_bgp_auth_key" {
  description = "Optional BGP MD5 auth key for the transit VIF (source from Secrets Manager)."
  type        = string
  default     = null
  sensitive   = true
}
