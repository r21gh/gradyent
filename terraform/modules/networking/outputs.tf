output "vpc_id" {
  description = "ID of the created VPC."
  value       = aws_vpc.this.id
}

output "vpc_cidr_block" {
  description = "Primary CIDR of the VPC."
  value       = aws_vpc.this.cidr_block
}

output "subnet_ids_by_tier" {
  description = "Map of tier name => list of subnet IDs across AZs."
  value = {
    for tier in var.subnet_tiers : tier => [
      for k, s in local.subnets : aws_subnet.this[k].id if s.tier == tier
    ]
  }
}

output "route_table_ids_by_tier" {
  description = "Map of tier name => route table ID (caller adds TGW/NFW/endpoint routes)."
  value       = { for tier in var.subnet_tiers : tier => aws_route_table.tier[tier].id }
}

output "internet_gateway_id" {
  description = "IGW ID if created, else null."
  value       = try(aws_internet_gateway.this[0].id, null)
}
