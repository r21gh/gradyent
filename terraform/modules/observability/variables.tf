variable "name_prefix" {
  description = "Org/env/region prefix for resource names."
  type        = string
}

variable "region" {
  description = "AWS region (for dashboard widgets and metric regions)."
  type        = string
}

variable "flow_log_vpc_ids" {
  description = "VPC IDs to enable VPC Flow Logs on (all ENIs). Logs go to S3 (archive) + CloudWatch (query)."
  type        = list(string)
  default     = []
}

variable "vpn_connections" {
  description = "Map of label => VPN connection ID. One 'tunnel down' alarm is created per connection."
  type        = map(string)
  default     = {}
}

variable "dx_connection_id" {
  description = "Direct Connect connection ID to alarm on (ConnectionState). Null to skip."
  type        = string
  default     = null
}

variable "transit_gateway_id" {
  description = "Transit Gateway ID for throughput / packet-drop alarms. Null to skip."
  type        = string
  default     = null
}

variable "alarm_kms_key_arn" {
  description = "KMS key ARN for encrypting log groups, S3 archive, and the SNS topic."
  type        = string
  default     = null
}

variable "flow_log_retention_days" {
  description = "CloudWatch retention for flow logs."
  type        = number
  default     = 30
}

variable "flow_log_archive_expiration_days" {
  description = "Days before flow-log objects in S3 expire (after transitioning to Glacier)."
  type        = number
  default     = 365
}

variable "alarm_subscriptions" {
  description = "Map of protocol => endpoint for SNS alarm delivery, e.g. { email = \"netops@gradyent.com\" }."
  type        = map(string)
  default     = {}
}

variable "tags" {
  description = "Tags merged onto every resource."
  type        = map(string)
  default     = {}
}
