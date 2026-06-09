################################################################################
# CloudWatch alarms for hybrid connectivity.
#
#   Per VPN connection:
#     * any-tunnel-down  (Minimum TunnelState < 1) -> redundancy reduced (warn).
#     * connection-down  (Maximum TunnelState < 1) -> both tunnels of a device down.
#   Direct Connect: ConnectionState < 1 -> DX bearer lost.
#   Transit Gateway: PacketDropCountNoRoute > 0 -> routing/segmentation problem.
#   Composite:
#     * connectivity-degraded -> DX down but >=1 VPN path up (running on backup).
#     * connectivity-outage   -> DX down AND every VPN connection down (hard outage).
################################################################################

# ---- VPN: any tunnel down (per connection) ----
resource "aws_cloudwatch_metric_alarm" "vpn_any_tunnel_down" {
  for_each = var.vpn_connections

  alarm_name          = "${var.name_prefix}-vpn-${each.key}-any-tunnel-down"
  alarm_description   = "At least one IPsec tunnel of VPN ${each.key} is DOWN (redundancy reduced)."
  namespace           = "AWS/VPN"
  metric_name         = "TunnelState"
  dimensions          = { VpnId = each.value }
  statistic           = "Minimum"
  comparison_operator = "LessThanThreshold"
  threshold           = 1
  period              = 60
  evaluation_periods  = 3
  datapoints_to_alarm = 2
  treat_missing_data  = "breaching"

  alarm_actions = [aws_sns_topic.alarms.arn]
  ok_actions    = [aws_sns_topic.alarms.arn]
  tags          = local.base_tags
}

# ---- VPN: whole connection down (both tunnels) ----
resource "aws_cloudwatch_metric_alarm" "vpn_connection_down" {
  for_each = var.vpn_connections

  alarm_name          = "${var.name_prefix}-vpn-${each.key}-connection-down"
  alarm_description   = "Both tunnels of VPN ${each.key} are DOWN."
  namespace           = "AWS/VPN"
  metric_name         = "TunnelState"
  dimensions          = { VpnId = each.value }
  statistic           = "Maximum"
  comparison_operator = "LessThanThreshold"
  threshold           = 1
  period              = 60
  evaluation_periods  = 3
  datapoints_to_alarm = 2
  treat_missing_data  = "breaching"

  alarm_actions = [aws_sns_topic.alarms.arn]
  ok_actions    = [aws_sns_topic.alarms.arn]
  tags          = local.base_tags
}

# ---- Direct Connect: connection state ----
resource "aws_cloudwatch_metric_alarm" "dx_connection_down" {
  count = var.dx_connection_id != null ? 1 : 0

  alarm_name          = "${var.name_prefix}-dx-connection-down"
  alarm_description   = "Direct Connect connection is DOWN — traffic should fail over to VPN."
  namespace           = "AWS/DX"
  metric_name         = "ConnectionState"
  dimensions          = { ConnectionId = var.dx_connection_id }
  statistic           = "Minimum"
  comparison_operator = "LessThanThreshold"
  threshold           = 1
  period              = 60
  evaluation_periods  = 3
  datapoints_to_alarm = 2
  treat_missing_data  = "breaching"

  alarm_actions = [aws_sns_topic.alarms.arn]
  ok_actions    = [aws_sns_topic.alarms.arn]
  tags          = local.base_tags
}

# ---- Transit Gateway: packets dropped due to no matching route ----
resource "aws_cloudwatch_metric_alarm" "tgw_no_route_drops" {
  count = var.transit_gateway_id != null ? 1 : 0

  alarm_name          = "${var.name_prefix}-tgw-no-route-drops"
  alarm_description   = "Transit Gateway dropping packets with no matching route (routing/segmentation issue)."
  namespace           = "AWS/TransitGateway"
  metric_name         = "PacketDropCountNoRoute"
  dimensions          = { TransitGateway = var.transit_gateway_id }
  statistic           = "Sum"
  comparison_operator = "GreaterThanThreshold"
  threshold           = 0
  period              = 300
  evaluation_periods  = 1
  treat_missing_data  = "notBreaching"

  alarm_actions = [aws_sns_topic.alarms.arn]
  tags          = local.base_tags
}

# ---- Composite: degraded (on VPN) vs full outage ----
locals {
  vpn_down_rule = join(" AND ", [
    for k, _ in var.vpn_connections :
    "ALARM(\"${aws_cloudwatch_metric_alarm.vpn_connection_down[k].alarm_name}\")"
  ])
  dx_down_rule = var.dx_connection_id != null ? "ALARM(\"${aws_cloudwatch_metric_alarm.dx_connection_down[0].alarm_name}\")" : "FALSE"
}

resource "aws_cloudwatch_composite_alarm" "degraded" {
  count = var.dx_connection_id != null && length(var.vpn_connections) > 0 ? 1 : 0

  alarm_name        = "${var.name_prefix}-connectivity-degraded"
  alarm_description = "DX is down but at least one VPN path is up — running on backup, investigate."
  # DX down AND NOT all VPN down.
  alarm_rule = "${local.dx_down_rule} AND NOT (${local.vpn_down_rule})"

  alarm_actions = [aws_sns_topic.alarms.arn]
  ok_actions    = [aws_sns_topic.alarms.arn]
  tags          = local.base_tags
}

resource "aws_cloudwatch_composite_alarm" "outage" {
  count = var.dx_connection_id != null && length(var.vpn_connections) > 0 ? 1 : 0

  alarm_name        = "${var.name_prefix}-connectivity-outage"
  alarm_description = "DX down AND all VPN connections down — on-prem<->AWS connectivity LOST (SEV1)."
  alarm_rule        = "${local.dx_down_rule} AND ${local.vpn_down_rule}"

  alarm_actions = [aws_sns_topic.alarms.arn]
  ok_actions    = [aws_sns_topic.alarms.arn]
  tags          = local.base_tags
}
