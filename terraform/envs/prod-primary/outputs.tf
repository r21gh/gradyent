output "transit_gateway_id" {
  description = "Primary TGW ID - feed into global/dx-gateway and the DR peering."
  value       = module.region.transit_gateway_id
}

output "transit_gateway_arn" {
  description = "Primary TGW ARN (for DX Gateway / peering associations)."
  value       = module.region.transit_gateway_arn
}

output "tgw_route_table_ids" {
  description = "Primary TGW route-table IDs by name (hub/spokes/onprem)."
  value       = module.region.tgw_route_table_ids
}

output "vpc_ids" {
  description = "Map of primary-region spoke VPC IDs."
  value       = module.region.vpc_ids
}

output "vpn_tunnel_outside_addresses" {
  description = "AWS-side tunnel IPs to configure on the on-prem routers."
  value       = module.region.vpn_tunnel_outside_addresses
}

output "sns_alarm_topic_arn" {
  description = "SNS topic ARN that network alarms publish to."
  value       = module.region.sns_alarm_topic_arn
}
