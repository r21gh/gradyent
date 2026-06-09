output "security_group_id" {
  description = "Security group protecting the interface endpoints (null if none created)."
  value       = try(aws_security_group.endpoints[0].id, null)
}

output "interface_endpoint_ids" {
  description = "Map of service => interface endpoint ID."
  value       = { for k, e in aws_vpc_endpoint.interface : k => e.id }
}

output "gateway_endpoint_ids" {
  description = "Map of service => gateway endpoint ID."
  value       = { for k, e in aws_vpc_endpoint.gateway : k => e.id }
}
