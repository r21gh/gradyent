output "firewall_arn" {
  description = "ARN of the Network Firewall."
  value       = aws_networkfirewall_firewall.this.arn
}

output "firewall_id" {
  description = "ID of the Network Firewall."
  value       = aws_networkfirewall_firewall.this.id
}

# Per-AZ firewall VPC endpoint IDs — used by the env layer to route spoke/egress traffic
# through the firewall (the route target for inspected paths).
output "firewall_endpoint_ids_by_az" {
  description = "Map of AZ => firewall sync-state VPC endpoint ID."
  value = {
    for ss in aws_networkfirewall_firewall.this.firewall_status[0].sync_states :
    ss.availability_zone => ss.attachment[0].endpoint_id
  }
}
