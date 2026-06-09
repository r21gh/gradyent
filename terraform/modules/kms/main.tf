################################################################################
# Customer-managed KMS keys for encryption at rest, one CMK per data domain.
#
# A few deliberate choices:
#   * Rotation is on and the deletion window defaults to 30 days.
#   * The key policy keeps administrators and users apart. Admins manage the key
#     lifecycle; they cannot necessarily decrypt data. Users can use the key but
#     cannot change its policy.
#   * The account root keeps admin access so we can never lock ourselves out of a
#     key (this is the AWS-recommended break-glass).
#   * Two ways to let AWS services use a key: grants (for resource services like S3
#     and RDS) and direct key-policy permission (for CloudWatch Logs and flow-log
#     delivery, which do not use grants).
################################################################################

data "aws_caller_identity" "current" {}
data "aws_partition" "current" {}

locals {
  base_tags  = merge(var.tags, { Module = "kms" })
  account_id = data.aws_caller_identity.current.account_id
  partition  = data.aws_partition.current.partition
}

data "aws_iam_policy_document" "key" {
  for_each = var.keys

  # Break-glass: the account root can administer the key.
  statement {
    sid       = "EnableRootAccountAdmin"
    effect    = "Allow"
    actions   = ["kms:*"]
    resources = ["*"]
    principals {
      type        = "AWS"
      identifiers = ["arn:${local.partition}:iam::${local.account_id}:root"]
    }
  }

  # Key administrators manage the lifecycle, not the data.
  dynamic "statement" {
    for_each = length(var.key_administrator_arns) > 0 ? [1] : []
    content {
      sid    = "KeyAdministration"
      effect = "Allow"
      actions = [
        "kms:Create*", "kms:Describe*", "kms:Enable*", "kms:List*", "kms:Put*",
        "kms:Update*", "kms:Revoke*", "kms:Disable*", "kms:Get*", "kms:Delete*",
        "kms:TagResource", "kms:UntagResource", "kms:ScheduleKeyDeletion", "kms:CancelKeyDeletion",
      ]
      resources = ["*"]
      principals {
        type        = "AWS"
        identifiers = var.key_administrator_arns
      }
    }
  }

  # Key users encrypt and decrypt only.
  dynamic "statement" {
    for_each = length(var.key_user_arns) > 0 ? [1] : []
    content {
      sid    = "KeyUsage"
      effect = "Allow"
      actions = [
        "kms:Encrypt", "kms:Decrypt", "kms:ReEncrypt*",
        "kms:GenerateDataKey*", "kms:DescribeKey",
      ]
      resources = ["*"]
      principals {
        type        = "AWS"
        identifiers = var.key_user_arns
      }
    }
  }

  # Resource services (S3, EBS, RDS, EKS) use the key through grants.
  dynamic "statement" {
    for_each = length(each.value.grant_services) > 0 ? [1] : []
    content {
      sid       = "AllowServiceGrants"
      effect    = "Allow"
      actions   = ["kms:CreateGrant", "kms:ListGrants", "kms:RevokeGrant"]
      resources = ["*"]
      principals {
        type        = "Service"
        identifiers = each.value.grant_services
      }
      condition {
        test     = "Bool"
        variable = "kms:GrantIsForAWSResource"
        values   = ["true"]
      }
    }
  }

  # Services that need direct usage (CloudWatch Logs, flow-log delivery), scoped to this account.
  dynamic "statement" {
    for_each = length(each.value.policy_services) > 0 ? [1] : []
    content {
      sid    = "AllowServiceDirectUse"
      effect = "Allow"
      actions = [
        "kms:Encrypt", "kms:Decrypt", "kms:ReEncrypt*",
        "kms:GenerateDataKey*", "kms:DescribeKey",
      ]
      resources = ["*"]
      principals {
        type        = "Service"
        identifiers = each.value.policy_services
      }
      condition {
        test     = "StringEquals"
        variable = "aws:SourceAccount"
        values   = [local.account_id]
      }
    }
  }
}

resource "aws_kms_key" "this" {
  for_each = var.keys

  description             = each.value.description
  enable_key_rotation     = var.rotation_enabled
  deletion_window_in_days = var.deletion_window_in_days
  policy                  = data.aws_iam_policy_document.key[each.key].json

  tags = merge(local.base_tags, { Name = "${var.name_prefix}-kms-${each.key}" })

  # Protect data: a CMK should not be destroyed by an accidental config change.
  # Remove this only when you have confirmed the key is no longer needed.
  lifecycle {
    prevent_destroy = true
  }
}

resource "aws_kms_alias" "this" {
  for_each = var.keys

  name          = "alias/${var.name_prefix}-${each.key}"
  target_key_id = aws_kms_key.this[each.key].key_id
}
