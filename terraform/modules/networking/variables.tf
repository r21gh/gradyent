variable "name" {
  description = "Logical name of this VPC (e.g. \"workload\", \"inspection\", \"shared-services\")."
  type        = string
}

variable "name_prefix" {
  description = "Org/env/region prefix applied to all resource names, e.g. \"gradyent-prod-euw1\"."
  type        = string
}

variable "cidr_block" {
  description = "Primary IPv4 CIDR for the VPC. Must not overlap on-prem or other VPCs."
  type        = string

  validation {
    condition     = can(cidrhost(var.cidr_block, 0))
    error_message = "cidr_block must be a valid IPv4 CIDR."
  }
}

variable "azs" {
  description = "Availability Zones to spread subnets across (typically 3)."
  type        = list(string)

  validation {
    condition     = length(var.azs) >= 2
    error_message = "Provide at least two AZs for high availability."
  }
}

variable "subnet_tiers" {
  description = <<-EOT
    Ordered list of subnet tier names. Each tier gets a dedicated CIDR block carved from the
    VPC, then one subnet per AZ inside that block. Order is significant and must stay stable
    (it determines each tier's CIDR) - append new tiers, never reorder.
    Example: ["workload", "data", "tgw", "firewall"].
  EOT
  type        = list(string)

  validation {
    condition     = length(var.subnet_tiers) == length(distinct(var.subnet_tiers))
    error_message = "subnet_tiers must be unique."
  }
}

variable "tier_newbits" {
  description = "Bits added to the VPC prefix to carve per-tier blocks. /16 + 4 => /20 tier blocks (up to 2^4 tiers)."
  type        = number
  default     = 4
}

variable "az_newbits" {
  description = "Bits added to a tier block to carve per-AZ subnets. /20 + 2 => /22 subnets (up to 2^2 AZs)."
  type        = number
  default     = 2
}

variable "create_internet_gateway" {
  description = "Whether to attach an Internet Gateway. MUST stay false for the workload VPC (no public internet for sensitive data)."
  type        = bool
  default     = false
}

variable "enable_dns_hostnames" {
  description = "Enable DNS hostnames (required for interface VPC endpoints / PrivateLink)."
  type        = bool
  default     = true
}

variable "tags" {
  description = "Tags merged onto every resource in this module."
  type        = map(string)
  default     = {}
}
