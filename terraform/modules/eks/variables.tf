variable "name_prefix" {
  description = "Org/env/region prefix for resource names."
  type        = string
}

variable "private_subnet_ids" {
  description = "Private subnets (workload tier) for the cluster ENIs and nodes."
  type        = list(string)
}

variable "secrets_kms_key_arn" {
  description = "KMS CMK ARN for EKS secrets envelope encryption."
  type        = string
}

variable "kubernetes_version" {
  description = "EKS control-plane version. Track the latest version EKS supports; confirm it is GA before applying."
  type        = string
  default     = "1.36"
}

variable "tags" {
  description = "Tags merged onto every resource."
  type        = map(string)
  default     = {}
}
