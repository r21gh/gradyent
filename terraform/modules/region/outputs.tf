output "transit_gateway_id" {
  description = "TGW ID (for DX Gateway association + cross-region peering)."
  value       = module.tgw.transit_gateway_id
}

output "transit_gateway_arn" {
  description = "TGW ARN."
  value       = module.tgw.transit_gateway_arn
}

output "tgw_route_table_ids" {
  description = "TGW route-table IDs by name (hub/spokes/onprem)."
  value       = module.tgw.route_table_ids
}

output "vpc_ids" {
  description = "Map of spoke VPC IDs."
  value = {
    workload   = module.vpc_workload.vpc_id
    inspection = module.vpc_inspection.vpc_id
    shared     = module.vpc_shared.vpc_id
  }
}

output "workload_private_subnet_ids" {
  description = "Workload-tier private subnets (for EKS)."
  value       = module.vpc_workload.subnet_ids_by_tier["workload"]
}

output "kms_key_arns" {
  description = "KMS CMK ARNs by domain."
  value       = module.kms.key_arns
}

output "sns_alarm_topic_arn" {
  description = "SNS topic for network alarms."
  value       = module.observability.sns_topic_arn
}

output "vpn_connection_ids" {
  description = "VPN connection IDs by device (empty if no VPN in this region)."
  value       = try(module.vpn[0].vpn_connection_ids, {})
}

output "vpn_tunnel_outside_addresses" {
  description = "AWS-side tunnel public IPs by device (for on-prem config)."
  value       = try(module.vpn[0].tunnel_outside_addresses, {})
}
