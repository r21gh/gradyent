output "transit_gateway_id" {
  description = "DR TGW ID - feed into global/dx-gateway association and cross-region peering."
  value       = module.region.transit_gateway_id
}

output "transit_gateway_arn" {
  description = "DR TGW ARN (for DX Gateway / peering associations)."
  value       = module.region.transit_gateway_arn
}

output "vpc_ids" {
  description = "Map of DR-region spoke VPC IDs."
  value       = module.region.vpc_ids
}

output "sns_alarm_topic_arn" {
  description = "SNS topic ARN that DR network alarms publish to."
  value       = module.region.sns_alarm_topic_arn
}
