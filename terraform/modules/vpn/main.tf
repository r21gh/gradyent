# Redundant Site-to-Site VPN. This is the backup path that takes over when Direct
# Connect is down.
#
# We create one customer gateway and one VPN connection per on-prem device, and ask
# for at least two devices, which gives four tunnels in total. Routing is BGP, so the
# switch from Direct Connect to VPN happens on its own and traffic spreads across the
# tunnels with ECMP. AWS initiates the tunnels and keeps them up, so a failover is just
# a routing change rather than a tunnel having to come up from cold.
#
# Only strong crypto is allowed (IKEv2, AES-GCM, SHA-2, elliptic-curve DH groups; see
# variables.tf). The pre-shared keys come from Secrets Manager, never from plain inputs.

locals {
  base_tags = merge(var.tags, { Module = "vpn" })

  # Resolve PSKs from Secrets Manager where ARNs are provided.
  psk_secret_arns = toset(compact(flatten([
    for k, cgw in var.customer_gateways : [cgw.tunnel1_psk_secret_arn, cgw.tunnel2_psk_secret_arn]
  ])))
}

data "aws_secretsmanager_secret_version" "psk" {
  for_each  = local.psk_secret_arns
  secret_id = each.value
}

# One Customer Gateway per on-prem device.
resource "aws_customer_gateway" "this" {
  for_each = var.customer_gateways

  type        = "ipsec.1"
  ip_address  = each.value.ip_address
  bgp_asn     = each.value.bgp_asn
  device_name = "${var.name_prefix}-cgw-${each.key}"

  tags = merge(local.base_tags, { Name = "${var.name_prefix}-cgw-${each.key}" })
}

# One VPN connection per device, terminated on the Transit Gateway, dynamic (BGP) routing.
resource "aws_vpn_connection" "this" {
  for_each = var.customer_gateways

  customer_gateway_id = aws_customer_gateway.this[each.key].id
  transit_gateway_id  = var.transit_gateway_id
  type                = "ipsec.1"
  static_routes_only  = false # BGP dynamic routing

  # ----- Tunnel 1 -----
  tunnel1_inside_cidr                  = each.value.tunnel1_inside_cidr
  tunnel1_preshared_key                = each.value.tunnel1_psk_secret_arn != null ? data.aws_secretsmanager_secret_version.psk[each.value.tunnel1_psk_secret_arn].secret_string : null
  tunnel1_ike_versions                 = var.ike_versions
  tunnel1_phase1_encryption_algorithms = var.phase1_encryption_algorithms
  tunnel1_phase2_encryption_algorithms = var.phase2_encryption_algorithms
  tunnel1_phase1_integrity_algorithms  = var.phase1_integrity_algorithms
  tunnel1_phase2_integrity_algorithms  = var.phase2_integrity_algorithms
  tunnel1_phase1_dh_group_numbers      = var.phase1_dh_group_numbers
  tunnel1_phase2_dh_group_numbers      = var.phase2_dh_group_numbers
  tunnel1_startup_action               = var.tunnel_startup_action
  tunnel1_dpd_timeout_action           = "restart"

  # ----- Tunnel 2 -----
  tunnel2_inside_cidr                  = each.value.tunnel2_inside_cidr
  tunnel2_preshared_key                = each.value.tunnel2_psk_secret_arn != null ? data.aws_secretsmanager_secret_version.psk[each.value.tunnel2_psk_secret_arn].secret_string : null
  tunnel2_ike_versions                 = var.ike_versions
  tunnel2_phase1_encryption_algorithms = var.phase1_encryption_algorithms
  tunnel2_phase2_encryption_algorithms = var.phase2_encryption_algorithms
  tunnel2_phase1_integrity_algorithms  = var.phase1_integrity_algorithms
  tunnel2_phase2_integrity_algorithms  = var.phase2_integrity_algorithms
  tunnel2_phase1_dh_group_numbers      = var.phase1_dh_group_numbers
  tunnel2_phase2_dh_group_numbers      = var.phase2_dh_group_numbers
  tunnel2_startup_action               = var.tunnel_startup_action
  tunnel2_dpd_timeout_action           = "restart"

  tags = merge(local.base_tags, { Name = "${var.name_prefix}-vpn-${each.key}" })
}

# The VPN attachment is created implicitly by AWS when a VPN connection terminates on a TGW.
# Look it up so we can drive segmentation (association/propagation) explicitly.
data "aws_ec2_transit_gateway_vpn_attachment" "this" {
  for_each = var.customer_gateways

  transit_gateway_id = var.transit_gateway_id
  vpn_connection_id  = aws_vpn_connection.this[each.key].id
}

resource "aws_ec2_transit_gateway_route_table_association" "this" {
  for_each = var.customer_gateways

  transit_gateway_attachment_id  = data.aws_ec2_transit_gateway_vpn_attachment.this[each.key].id
  transit_gateway_route_table_id = var.associate_route_table_id
}

# Propagate on-prem (BGP-learned) routes into the spoke/hub route tables.
resource "aws_ec2_transit_gateway_route_table_propagation" "this" {
  for_each = {
    for pair in setproduct(keys(var.customer_gateways), var.propagate_route_table_ids) :
    "${pair[0]}-${pair[1]}" => { cgw = pair[0], rt = pair[1] }
  }

  transit_gateway_attachment_id  = data.aws_ec2_transit_gateway_vpn_attachment.this[each.value.cgw].id
  transit_gateway_route_table_id = each.value.rt
}
