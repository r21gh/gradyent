output "transit_gateway_id" {
  description = "ID of the Transit Gateway."
  value       = aws_ec2_transit_gateway.this.id
}

output "transit_gateway_arn" {
  description = "ARN of the Transit Gateway (needed for DX Gateway / peering associations)."
  value       = aws_ec2_transit_gateway.this.arn
}

output "amazon_side_asn" {
  description = "Amazon-side ASN of this TGW."
  value       = aws_ec2_transit_gateway.this.amazon_side_asn
}

output "route_table_ids" {
  description = "Map of route-table name => TGW route-table ID (for static routes to NFW, etc.)."
  value       = { for k, rt in aws_ec2_transit_gateway_route_table.this : k => rt.id }
}

output "vpc_attachment_ids" {
  description = "Map of attachment name => attachment ID."
  value       = { for k, a in aws_ec2_transit_gateway_vpc_attachment.this : k => a.id }
}
