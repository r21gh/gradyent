# AWS Network Firewall: one central place to inspect outbound and east-west traffic.
#
# Egress is default-deny. The stateful policy only lets through the domains on the
# allow-list and drops everything else, so a compromised workload cannot quietly ship
# sensitive data out to some random host. Rules are evaluated in strict order so the
# policy is predictable and easy to audit, and both alert and flow logs go to an
# encrypted CloudWatch log group.
#
# This module owns the firewall, its policy, and its logging. Steering traffic through
# it (TGW appliance mode plus route tables) is done in the env layer.

locals {
  base_tags = merge(var.tags, { Module = "firewall" })
}

# Stateful rule group: allow-list of egress FQDNs (TLS SNI + HTTP Host).
resource "aws_networkfirewall_rule_group" "domain_allowlist" {
  name     = "${var.name_prefix}-egress-allowlist"
  type     = "STATEFUL"
  capacity = 256

  rule_group {
    rule_variables {
      ip_sets {
        key = "HOME_NET"
        ip_set {
          definition = var.home_net_cidrs
        }
      }
    }

    rules_source {
      rules_source_list {
        generated_rules_type = "ALLOWLIST"
        target_types         = ["TLS_SNI", "HTTP_HOST"]
        targets              = var.allowed_egress_domains
      }
    }
  }

  tags = merge(local.base_tags, { Name = "${var.name_prefix}-egress-allowlist" })
}

resource "aws_networkfirewall_firewall_policy" "this" {
  name = "${var.name_prefix}-fw-policy"

  firewall_policy {
    # Stateless: forward everything to the stateful engine for inspection.
    stateless_default_actions          = ["aws:forward_to_sfe"]
    stateless_fragment_default_actions = ["aws:forward_to_sfe"]

    # Stateful: strict order, default DROP (anything not explicitly allowed is dropped).
    stateful_engine_options {
      rule_order = "STRICT_ORDER"
    }
    stateful_default_actions = ["aws:drop_strict", "aws:alert_strict"]

    stateful_rule_group_reference {
      priority     = 100
      resource_arn = aws_networkfirewall_rule_group.domain_allowlist.arn
    }
  }

  tags = merge(local.base_tags, { Name = "${var.name_prefix}-fw-policy" })
}

resource "aws_networkfirewall_firewall" "this" {
  name                = "${var.name_prefix}-nfw"
  firewall_policy_arn = aws_networkfirewall_firewall_policy.this.arn
  vpc_id              = var.vpc_id

  dynamic "subnet_mapping" {
    for_each = toset(var.subnet_ids)
    content {
      subnet_id = subnet_mapping.value
    }
  }

  tags = merge(local.base_tags, { Name = "${var.name_prefix}-nfw" })
}

resource "aws_cloudwatch_log_group" "fw" {
  for_each = toset(["alert", "flow"])

  name              = "/aws/networkfirewall/${var.name_prefix}/${each.key}"
  retention_in_days = var.log_retention_days
  kms_key_id        = var.log_kms_key_arn

  tags = local.base_tags
}

resource "aws_networkfirewall_logging_configuration" "this" {
  firewall_arn = aws_networkfirewall_firewall.this.arn

  logging_configuration {
    dynamic "log_destination_config" {
      for_each = toset(["ALERT", "FLOW"])
      content {
        log_type             = log_destination_config.value
        log_destination_type = "CloudWatchLogs"
        log_destination = {
          logGroup = aws_cloudwatch_log_group.fw[lower(log_destination_config.value)].name
        }
      }
    }
  }
}
