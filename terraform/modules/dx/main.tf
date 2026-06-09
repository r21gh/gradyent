################################################################################
# Direct Connect - the PRIMARY on-prem<->AWS path.
#
#   * DX Gateway (global) fans the single circuit out to a TGW in EACH region.
#   * Transit VIF carries BGP; on-prem prefers DX via local-pref (see docs/design.md#routing).
#   * allowed_prefixes per association controls which AWS CIDRs are advertised to on-prem.
#   * MACsec encrypts the circuit at layer 2 (configured on the dxcon connection itself).
#
# The physical connection (dxcon-...) is ordered out-of-band; we reference it by ID.
################################################################################

locals {
  base_tags = merge(var.tags, { Module = "dx" })
}

resource "aws_dx_gateway" "this" {
  name            = "${var.name_prefix}-dxgw"
  amazon_side_asn = var.dx_gateway_asn
}

# Transit VIF is required to reach a Transit Gateway via a DX Gateway.
resource "aws_dx_transit_virtual_interface" "this" {
  connection_id  = var.dx_connection_id
  dx_gateway_id  = aws_dx_gateway.this.id
  name           = "${var.name_prefix}-transit-vif"
  vlan           = var.transit_vif_vlan
  address_family = "ipv4"
  bgp_asn        = var.transit_vif_bgp_asn
  bgp_auth_key   = var.transit_vif_bgp_auth_key
  mtu            = 8500 # jumbo frames for high-throughput ML data transfer

  tags = merge(local.base_tags, { Name = "${var.name_prefix}-transit-vif" })
}

# Associate the DX Gateway with each region's TGW, advertising that region's prefixes on-prem.
resource "aws_dx_gateway_association" "this" {
  for_each = var.tgw_associations

  dx_gateway_id         = aws_dx_gateway.this.id
  associated_gateway_id = each.value.transit_gateway_id
  allowed_prefixes      = each.value.allowed_prefixes
}
