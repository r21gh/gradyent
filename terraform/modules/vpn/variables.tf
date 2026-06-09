variable "name_prefix" {
  description = "Org/env/region prefix for resource names, e.g. \"gradyent-prod-euw1\"."
  type        = string
}

variable "transit_gateway_id" {
  description = "Transit Gateway the VPN connections attach to."
  type        = string
}

variable "customer_gateways" {
  description = <<-EOT
    On-prem VPN endpoints. Provide TWO for device-level redundancy (one VPN connection is
    created per entry, each with two tunnels => 4 tunnels total, active/active via TGW ECMP).
      ip_address          : public IP of the on-prem router.
      bgp_asn             : on-prem BGP ASN (e.g. 65000).
      tunnel1_inside_cidr : /30 from the 169.254.0.0/16 APIPA range, unique across ALL tunnels.
      tunnel2_inside_cidr : second unique /30.
      tunnel1_psk_secret_arn / tunnel2_psk_secret_arn :
                            Secrets Manager ARNs holding the IPsec pre-shared keys.
                            If null, AWS generates a PSK (retrievable from the connection) -
                            acceptable for non-prod, but supply secrets for production.
  EOT
  type = map(object({
    ip_address             = string
    bgp_asn                = number
    tunnel1_inside_cidr    = string
    tunnel2_inside_cidr    = string
    tunnel1_psk_secret_arn = optional(string)
    tunnel2_psk_secret_arn = optional(string)
  }))

  validation {
    condition     = length(var.customer_gateways) >= 2
    error_message = "Provide at least two customer gateways so VPN survives a single on-prem device failure."
  }

  # Tunnel inside addresses must come from the link-local APIPA range AWS reserves for them.
  validation {
    condition = alltrue(flatten([
      for cgw in values(var.customer_gateways) : [
        startswith(cgw.tunnel1_inside_cidr, "169.254."),
        startswith(cgw.tunnel2_inside_cidr, "169.254."),
      ]
    ]))
    error_message = "Tunnel inside CIDRs must be /30s from 169.254.0.0/16."
  }
}

variable "associate_route_table_id" {
  description = "TGW route-table ID the VPN attachments ASSOCIATE with (the \"onprem\" table)."
  type        = string
}

variable "propagate_route_table_ids" {
  description = "TGW route-table IDs the VPN-learned on-prem routes PROPAGATE into (e.g. spokes, hub)."
  type        = list(string)
  default     = []
}

# ---- Strong-crypto tunnel defaults (overridable, but defaults are the secure baseline) ----

variable "ike_versions" {
  description = "Permitted IKE versions. IKEv2 only by default."
  type        = list(string)
  default     = ["ikev2"]
}

variable "phase1_encryption_algorithms" {
  description = "IKE phase-1 encryption. AEAD (AES-GCM) only."
  type        = list(string)
  default     = ["AES256-GCM-16"]
}

variable "phase2_encryption_algorithms" {
  description = "IKE phase-2 encryption. AEAD (AES-GCM) only."
  type        = list(string)
  default     = ["AES256-GCM-16"]
}

variable "phase1_integrity_algorithms" {
  description = "IKE phase-1 integrity. SHA-2 family only."
  type        = list(string)
  default     = ["SHA2-256", "SHA2-384", "SHA2-512"]
}

variable "phase2_integrity_algorithms" {
  description = "IKE phase-2 integrity. SHA-2 family only."
  type        = list(string)
  default     = ["SHA2-256", "SHA2-384", "SHA2-512"]
}

variable "phase1_dh_group_numbers" {
  description = "IKE phase-1 DH groups. ECP groups (19-21) only - no legacy MODP <14."
  type        = list(number)
  default     = [19, 20, 21]
}

variable "phase2_dh_group_numbers" {
  description = "IKE phase-2 DH groups (PFS). ECP groups (19-21) only."
  type        = list(number)
  default     = [19, 20, 21]
}

variable "tunnel_startup_action" {
  description = "Who initiates the tunnel. \"start\" => AWS initiates so tunnels stay up (failover is then pure routing)."
  type        = string
  default     = "start"
}

variable "tags" {
  description = "Tags merged onto every resource."
  type        = map(string)
  default     = {}
}
