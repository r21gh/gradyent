variable "name_prefix" {
  description = "Org/env/region prefix for resource names."
  type        = string
}

variable "vpc_id" {
  description = "Inspection VPC the firewall lives in."
  type        = string
}

variable "subnet_ids" {
  description = "Firewall subnets, one per AZ (dedicated /28+ subnets in the inspection VPC)."
  type        = list(string)
}

variable "allowed_egress_domains" {
  description = <<-EOT
    FQDN allow-list for outbound traffic. Everything else is dropped (default-deny egress).
    Use a leading dot for wildcard subdomains, e.g. ".amazonaws.com", ".pypi.org".
  EOT
  type        = list(string)
  default     = [".amazonaws.com", ".pypi.org", ".pythonhosted.org", ".docker.io", ".ghcr.io"]
}

variable "home_net_cidrs" {
  description = "CIDRs treated as the protected \"home\" network (the region's VPC supernet + on-prem)."
  type        = list(string)
}

variable "log_kms_key_arn" {
  description = "KMS key ARN for encrypting firewall logs."
  type        = string
  default     = null
}

variable "log_retention_days" {
  description = "CloudWatch retention for firewall alert/flow logs."
  type        = number
  default     = 90
}

variable "tags" {
  description = "Tags merged onto every resource."
  type        = map(string)
  default     = {}
}
