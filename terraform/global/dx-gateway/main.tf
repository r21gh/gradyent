module "dx" {
  source                   = "../../modules/dx"
  name_prefix              = local.name_prefix
  dx_gateway_asn           = local.dx_gateway_asn
  dx_connection_id         = var.dx_connection_id
  transit_vif_bgp_asn      = var.onprem_bgp_asn
  transit_vif_bgp_auth_key = var.transit_vif_bgp_auth_key

  tgw_associations = {
    euw1 = {
      transit_gateway_id = data.terraform_remote_state.primary.outputs.transit_gateway_id
      allowed_prefixes   = [local.region_supernets.euw1]
    }
    euc1 = {
      transit_gateway_id = data.terraform_remote_state.dr.outputs.transit_gateway_id
      allowed_prefixes   = [local.region_supernets.euc1]
    }
  }
  tags = local.common_tags
}
