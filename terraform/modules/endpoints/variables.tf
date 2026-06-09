variable "name_prefix" {
  description = "Org/env/region prefix for resource names."
  type        = string
}

variable "region" {
  description = "AWS region (used to build service names, e.g. com.amazonaws.<region>.s3)."
  type        = string
}

variable "vpc_id" {
  description = "VPC in which to create the endpoints (typically the shared-services VPC)."
  type        = string
}

variable "subnet_ids" {
  description = "Subnets (one per AZ) for interface endpoint ENIs."
  type        = list(string)
}

variable "route_table_ids" {
  description = "Route table IDs to attach GATEWAY endpoints (S3/DynamoDB) to."
  type        = list(string)
  default     = []
}

variable "interface_services" {
  description = <<-EOT
    Short service names to create INTERFACE endpoints for (PrivateLink). Defaults cover the
    services an EKS/ML workload needs without any internet path.
  EOT
  type        = list(string)
  default = [
    "ecr.api", "ecr.dkr", "sts", "kms", "logs", "monitoring",
    "ssm", "ssmmessages", "ec2messages", "secretsmanager", "elasticloadbalancing",
  ]
}

variable "gateway_services" {
  description = "Service names for GATEWAY endpoints (free). S3 + DynamoDB."
  type        = list(string)
  default     = ["s3", "dynamodb"]
}

variable "allowed_cidr_blocks" {
  description = "CIDRs allowed to reach the interface endpoints on 443 (e.g. the region's VPC supernet)."
  type        = list(string)
}

variable "endpoint_policy_json" {
  description = "Optional restrictive endpoint policy (JSON) applied to interface endpoints. Null = default full access scoped by SG/IAM."
  type        = string
  default     = null
}

variable "tags" {
  description = "Tags merged onto every resource."
  type        = map(string)
  default     = {}
}
