variable "deploy_role_arn" {
  description = "IAM role ARN Terraform assumes to deploy this stack."
  type        = string
}

variable "hosted_zone_id" {
  description = "Existing Route 53 hosted zone ID."
  type        = string
}

variable "app_fqdn" {
  description = "FQDN clients use, e.g. ml.gradyent.internal."
  type        = string
}

variable "primary_endpoint_ip" {
  description = "Primary (eu-west-1) endpoint IP to health-check. Placeholder: use the real NLB/ALB."
  type        = string
}

variable "primary_record_target" {
  description = "DNS target served while the primary is healthy (e.g. the primary NLB/ALB name)."
  type        = string
}

variable "dr_record_target" {
  description = "DNS target served when the primary health check fails (the DR endpoint)."
  type        = string
}
