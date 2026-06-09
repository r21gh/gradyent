output "vpn_connection_ids" {
  description = "Map of device name => VPN connection ID."
  value       = { for k, v in aws_vpn_connection.this : k => v.id }
}

output "customer_gateway_ids" {
  description = "Map of device name => customer gateway ID."
  value       = { for k, c in aws_customer_gateway.this : k => c.id }
}

output "tunnel_outside_addresses" {
  description = "Map of device name => the two AWS-side tunnel public IPs (for on-prem config)."
  value = {
    for k, v in aws_vpn_connection.this : k => [
      v.tunnel1_address,
      v.tunnel2_address,
    ]
  }
}

output "vpn_attachment_ids" {
  description = "Map of device name => TGW VPN attachment ID (used by alarms/monitoring)."
  value       = { for k, a in data.aws_ec2_transit_gateway_vpn_attachment.this : k => a.id }
}

# Surfaced for CloudWatch alarms - each tunnel is monitored individually.
output "tunnel_count" {
  description = "Total IPsec tunnels (2 per connection)."
  value       = length(aws_vpn_connection.this) * 2
}
