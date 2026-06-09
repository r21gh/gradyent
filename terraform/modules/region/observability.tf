# Flow logs, connectivity alarms, and the dashboard. Passing the VPN connection IDs in
# lets the composite alarm tell "degraded, running on VPN" apart from a full outage.
module "observability" {
  source              = "../observability"
  name_prefix         = var.name_prefix
  region              = var.region
  flow_log_vpc_ids    = local.all_vpc_ids
  transit_gateway_id  = module.tgw.transit_gateway_id
  dx_connection_id    = var.dx_connection_id
  vpn_connections     = try(module.vpn[0].vpn_connection_ids, {})
  alarm_kms_key_arn   = module.kms.key_arns["logs"]
  alarm_subscriptions = var.alarm_subscriptions
  tags                = local.tags
}
