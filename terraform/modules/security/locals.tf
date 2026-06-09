data "aws_caller_identity" "current" {}
data "aws_partition" "current" {}

locals {
  tags       = merge(var.tags, { Module = "security" })
  account_id = data.aws_caller_identity.current.account_id
  partition  = data.aws_partition.current.partition

  # Security Hub standard ARNs are region-qualified.
  fsbp_arn = "arn:${local.partition}:securityhub:${var.region}::standards/aws-foundational-security-best-practices/v/1.0.0"
  cis_arn  = "arn:${local.partition}:securityhub:${var.region}::standards/cis-aws-foundations-benchmark/v/1.4.0"
}
