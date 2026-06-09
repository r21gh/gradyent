variable "name_prefix" {
  description = "Org/env/region prefix for resource names, e.g. \"acme-prod-euw1\"."
  type        = string
}

variable "amazon_side_asn" {
  description = "Amazon-side BGP ASN for this Transit Gateway (must be unique per region in the design)."
  type        = number
}

variable "route_table_names" {
  description = <<-EOT
    Names of the TGW route tables to create for segmentation. Typical set:
      ["hub", "spokes", "onprem"]
    - "spokes" : workload/shared attachments associate here; default route -> inspection.
    - "onprem" : DX/VPN attachments associate here; can reach spokes directly.
    - "hub"    : inspection VPC attachment; sees everything.
  EOT
  type        = list(string)
}

variable "vpc_attachments" {
  description = <<-EOT
    Map of attachment name => attachment config.
      vpc_id       : VPC to attach.
      subnet_ids   : one TGW subnet per AZ.
      associate_to : route-table name this attachment is ASSOCIATED with (whose routes it uses).
      propagate_to : route-table names this attachment's routes are PROPAGATED into.
    Association controls what an attachment can reach; propagation controls who can reach it.
  EOT
  type = map(object({
    vpc_id       = string
    subnet_ids   = list(string)
    associate_to = string
    propagate_to = list(string)
  }))
  default = {}
}

variable "appliance_mode_attachments" {
  description = "Attachment names that require appliance mode (stateful firewall flow symmetry). Usually the inspection VPC."
  type        = set(string)
  default     = []
}

variable "tags" {
  description = "Tags merged onto every resource."
  type        = map(string)
  default     = {}
}
