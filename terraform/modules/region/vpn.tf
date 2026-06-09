# Site-to-Site VPN, the regional failover path. Skipped when customer_gateways is empty
# (for example a DR region that reaches AWS over Direct Connect only).
module "vpn" {
  source = "../vpn"
  count  = length(var.customer_gateways) > 0 ? 1 : 0

  name_prefix              = var.name_prefix
  transit_gateway_id       = module.tgw.transit_gateway_id
  customer_gateways        = var.customer_gateways
  associate_route_table_id = module.tgw.route_table_ids["onprem"]
  propagate_route_table_ids = [
    module.tgw.route_table_ids["spokes"],
    module.tgw.route_table_ids["hub"],
  ]
  tags = local.tags
}
