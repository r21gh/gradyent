variable "name_prefix" {
  description = "Org/env prefix for resource names, e.g. \"gradyent-prod\"."
  type        = string
}

variable "dx_gateway_asn" {
  description = "Amazon-side BGP ASN for the Direct Connect Gateway (global). Distinct from each TGW ASN."
  type        = number
}

variable "dx_connection_id" {
  description = <<-EOT
    ID of the PHYSICAL Direct Connect connection (dxcon-...). Ordered out-of-band from AWS /
    the colo provider (LOA-CFA cross-connect) and imported/referenced here.
    MACsec (layer-2 encryption) is enabled on this connection where the port supports it.
  EOT
  type        = string
}

variable "transit_vif_vlan" {
  description = "802.1Q VLAN for the transit virtual interface."
  type        = number
  default     = 4094
}

variable "transit_vif_bgp_asn" {
  description = "On-prem BGP ASN peering over the transit VIF (e.g. 65000)."
  type        = number
}

variable "transit_vif_bgp_auth_key" {
  description = "Optional BGP MD5 auth key for the transit VIF. Strongly recommended; source from Secrets Manager."
  type        = string
  default     = null
  sensitive   = true
}

variable "tgw_associations" {
  description = <<-EOT
    Map of region label => association to a Transit Gateway.
      transit_gateway_id : the TGW to associate with this DX Gateway.
      allowed_prefixes   : AWS-side CIDRs advertised TO on-prem over DX for that region
                           (e.g. ["10.10.0.0/14"] for the primary region's VPCs).
  EOT
  type = map(object({
    transit_gateway_id = string
    allowed_prefixes   = list(string)
  }))
}

variable "tags" {
  description = "Tags merged onto every resource."
  type        = map(string)
  default     = {}
}
