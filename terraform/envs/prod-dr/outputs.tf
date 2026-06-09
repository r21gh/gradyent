output "transit_gateway_id" {
  description = "DR TGW ID — feed into global/dx-gateway association and cross-region peering."
  value       = module.region.transit_gateway_id
}

output "transit_gateway_arn" {
  value = module.region.transit_gateway_arn
}

output "vpc_ids" {
  value = module.region.vpc_ids
}

output "sns_alarm_topic_arn" {
  value = module.region.sns_alarm_topic_arn
}
