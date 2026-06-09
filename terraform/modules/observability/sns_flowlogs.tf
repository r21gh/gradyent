################################################################################
# Alerting (SNS) + VPC Flow Logs (CloudWatch live query + S3 encrypted archive).
################################################################################

data "aws_caller_identity" "current" {}

locals {
  base_tags = merge(var.tags, { Module = "observability" })
}

# ---- SNS alerting ----
resource "aws_sns_topic" "alarms" {
  name              = "${var.name_prefix}-network-alarms"
  kms_master_key_id = var.alarm_kms_key_arn
  tags              = local.base_tags
}

resource "aws_sns_topic_subscription" "this" {
  for_each = var.alarm_subscriptions

  topic_arn = aws_sns_topic.alarms.arn
  protocol  = each.key
  endpoint  = each.value
}

# ---- Flow log archive bucket (encrypted, private, lifecycle to Glacier) ----
resource "aws_s3_bucket" "flow_logs" {
  count  = length(var.flow_log_vpc_ids) > 0 ? 1 : 0
  bucket = "${var.name_prefix}-vpc-flow-logs-${data.aws_caller_identity.current.account_id}"
  tags   = local.base_tags
}

resource "aws_s3_bucket_public_access_block" "flow_logs" {
  count                   = length(var.flow_log_vpc_ids) > 0 ? 1 : 0
  bucket                  = aws_s3_bucket.flow_logs[0].id
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

resource "aws_s3_bucket_server_side_encryption_configuration" "flow_logs" {
  count  = length(var.flow_log_vpc_ids) > 0 ? 1 : 0
  bucket = aws_s3_bucket.flow_logs[0].id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm     = var.alarm_kms_key_arn != null ? "aws:kms" : "AES256"
      kms_master_key_id = var.alarm_kms_key_arn
    }
    bucket_key_enabled = true
  }
}

resource "aws_s3_bucket_lifecycle_configuration" "flow_logs" {
  count  = length(var.flow_log_vpc_ids) > 0 ? 1 : 0
  bucket = aws_s3_bucket.flow_logs[0].id

  rule {
    id     = "archive-then-expire"
    status = "Enabled"

    transition {
      days          = 30
      storage_class = "GLACIER"
    }
    expiration {
      days = var.flow_log_archive_expiration_days
    }
  }
}

# ---- CloudWatch log group for live flow-log query ----
resource "aws_cloudwatch_log_group" "flow_logs" {
  count             = length(var.flow_log_vpc_ids) > 0 ? 1 : 0
  name              = "/aws/vpc-flow-logs/${var.name_prefix}"
  retention_in_days = var.flow_log_retention_days
  kms_key_id        = var.alarm_kms_key_arn
  tags              = local.base_tags
}

data "aws_iam_policy_document" "flow_log_assume" {
  count = length(var.flow_log_vpc_ids) > 0 ? 1 : 0
  statement {
    actions = ["sts:AssumeRole"]
    principals {
      type        = "Service"
      identifiers = ["vpc-flow-logs.amazonaws.com"]
    }
  }
}

data "aws_iam_policy_document" "flow_log_permissions" {
  count = length(var.flow_log_vpc_ids) > 0 ? 1 : 0
  statement {
    actions = [
      "logs:CreateLogStream", "logs:PutLogEvents",
      "logs:DescribeLogGroups", "logs:DescribeLogStreams",
    ]
    resources = ["${aws_cloudwatch_log_group.flow_logs[0].arn}:*"]
  }
}

resource "aws_iam_role" "flow_log" {
  count              = length(var.flow_log_vpc_ids) > 0 ? 1 : 0
  name               = "${var.name_prefix}-flow-log-role"
  assume_role_policy = data.aws_iam_policy_document.flow_log_assume[0].json
  tags               = local.base_tags
}

resource "aws_iam_role_policy" "flow_log" {
  count  = length(var.flow_log_vpc_ids) > 0 ? 1 : 0
  name   = "flow-log-cw"
  role   = aws_iam_role.flow_log[0].id
  policy = data.aws_iam_policy_document.flow_log_permissions[0].json
}

# Two flow logs per VPC: one to S3 (cheap archive), one to CloudWatch (live query/alarms).
resource "aws_flow_log" "s3" {
  for_each = toset(var.flow_log_vpc_ids)

  vpc_id                   = each.value
  traffic_type             = "ALL"
  log_destination_type     = "s3"
  log_destination          = aws_s3_bucket.flow_logs[0].arn
  max_aggregation_interval = 600 # 10 min — fewer records, lower cost

  tags = merge(local.base_tags, { Name = "${var.name_prefix}-flowlog-s3" })
}

resource "aws_flow_log" "cw" {
  for_each = toset(var.flow_log_vpc_ids)

  vpc_id                   = each.value
  traffic_type             = "ALL"
  log_destination          = aws_cloudwatch_log_group.flow_logs[0].arn
  iam_role_arn             = aws_iam_role.flow_log[0].arn
  max_aggregation_interval = 60

  tags = merge(local.base_tags, { Name = "${var.name_prefix}-flowlog-cw" })
}
