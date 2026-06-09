output "transit_gateway_id" {
  description = "Primary TGW ID - feed into global/dx-gateway and the DR peering."
  value       = module.region.transit_gateway_id
}

output "transit_gateway_arn" {
  value = module.region.transit_gateway_arn
}

output "tgw_route_table_ids" {
  value = module.region.tgw_route_table_ids
}

output "vpc_ids" {
  value = module.region.vpc_ids
}

output "vpn_tunnel_outside_addresses" {
  description = "AWS-side tunnel IPs to configure on the on-prem routers."
  value       = module.region.vpn_tunnel_outside_addresses
}

output "sns_alarm_topic_arn" {
  value = module.region.sns_alarm_topic_arn
}
