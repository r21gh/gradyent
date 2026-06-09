################################################################################
# Operational dashboard — single pane for hybrid connectivity health.
################################################################################

locals {
  # NOTE: do NOT flatten — CloudWatch dashboard metrics are an array of metric-arrays, and
  # flatten() is recursive and would destroy each metric-array's structure.
  vpn_state_metrics = [
    for label, id in var.vpn_connections :
    ["AWS/VPN", "TunnelState", "VpnId", id, { label = "VPN ${label}", stat = "Minimum" }]
  ]

  dashboard_body = jsonencode({
    widgets = concat(
      [
        {
          type       = "text", x = 0, y = 0, width = 24, height = 2,
          properties = { markdown = "# ${var.name_prefix} — Hybrid Connectivity\nDX (primary) · VPN (failover) · Transit Gateway. Tunnel state 1=up, 0=down." }
        },
        {
          type = "metric", x = 0, y = 2, width = 12, height = 6,
          properties = {
            title   = "VPN tunnel state (min across tunnels)",
            region  = var.region,
            view    = "timeSeries",
            stacked = false,
            yAxis   = { left = { min = 0, max = 1 } },
            metrics = local.vpn_state_metrics,
          }
        },
      ],
      var.dx_connection_id != null ? [
        {
          type = "metric", x = 12, y = 2, width = 12, height = 6,
          properties = {
            title  = "Direct Connect state & throughput",
            region = var.region,
            view   = "timeSeries",
            yAxis  = { left = { min = 0, max = 1 } },
            metrics = [
              ["AWS/DX", "ConnectionState", "ConnectionId", var.dx_connection_id, { label = "DX state" }],
              ["AWS/DX", "ConnectionBpsEgress", "ConnectionId", var.dx_connection_id, { label = "Egress bps", yAxis = "right" }],
              ["AWS/DX", "ConnectionBpsIngress", "ConnectionId", var.dx_connection_id, { label = "Ingress bps", yAxis = "right" }],
            ],
          }
        }
      ] : [],
      var.transit_gateway_id != null ? [
        {
          type = "metric", x = 0, y = 8, width = 24, height = 6,
          properties = {
            title  = "Transit Gateway throughput & drops",
            region = var.region,
            view   = "timeSeries",
            metrics = [
              ["AWS/TransitGateway", "BytesIn", "TransitGateway", var.transit_gateway_id],
              ["AWS/TransitGateway", "BytesOut", "TransitGateway", var.transit_gateway_id],
              ["AWS/TransitGateway", "PacketDropCountNoRoute", "TransitGateway", var.transit_gateway_id, { yAxis = "right" }],
              ["AWS/TransitGateway", "PacketDropCountBlackhole", "TransitGateway", var.transit_gateway_id, { yAxis = "right" }],
            ],
          }
        }
      ] : [],
    )
  })
}

resource "aws_cloudwatch_dashboard" "this" {
  dashboard_name = "${var.name_prefix}-hybrid-connectivity"
  dashboard_body = local.dashboard_body
}
