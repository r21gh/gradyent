################################################################################
# Customer-managed KMS keys — encryption at rest, one CMK per data domain.
#
#   * Rotation on by default; 30-day deletion window.
#   * Key policy SEPARATES administrators from users (least privilege): admins manage the key
#     lifecycle but cannot necessarily decrypt; users can use but not change policy.
#   * Account root retains break-glass admin per AWS guidance (avoid locking yourself out).
################################################################################

data "aws_caller_identity" "current" {}

locals {
  base_tags  = merge(var.tags, { Module = "kms" })
  account_id = data.aws_caller_identity.current.account_id
}

data "aws_iam_policy_document" "key" {
  for_each = var.keys

  # Break-glass: account root can administer (prevents an unmanageable key).
  statement {
    sid       = "EnableRootAccountAdmin"
    effect    = "Allow"
    actions   = ["kms:*"]
    resources = ["*"]
    principals {
      type        = "AWS"
      identifiers = ["arn:aws:iam::${local.account_id}:root"]
    }
  }

  # Key administrators: manage lifecycle, not data.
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

  # Key users: encrypt/decrypt only.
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

  # Allow the named AWS service (if any) to use the key via grants.
  dynamic "statement" {
    for_each = each.value.service != null ? [each.value.service] : []
    content {
      sid       = "AllowServiceViaGrant"
      effect    = "Allow"
      actions   = ["kms:CreateGrant", "kms:ListGrants", "kms:RevokeGrant"]
      resources = ["*"]
      principals {
        type        = "Service"
        identifiers = [statement.value]
      }
      condition {
        test     = "Bool"
        variable = "kms:GrantIsForAWSResource"
        values   = ["true"]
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
}

resource "aws_kms_alias" "this" {
  for_each = var.keys

  name          = "alias/${var.name_prefix}-${each.key}"
  target_key_id = aws_kms_key.this[each.key].key_id
}
