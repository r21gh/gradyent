################################################################################
# Transit Gateway hub.
#
#   * ECMP enabled  -> active/active across the VPN tunnels during DX failover.
#   * Default route-table association/propagation DISABLED -> we wire segmentation
#     explicitly via named route tables (least surprise, auditable).
#   * DNS support on so PrivateLink/endpoint resolution works across attachments.
################################################################################

locals {
  base_tags = merge(var.tags, { Module = "transit-gateway" })
}

resource "aws_ec2_transit_gateway" "this" {
  description      = "${var.name_prefix} hub"
  amazon_side_asn  = var.amazon_side_asn
  vpn_ecmp_support = "enable"
  dns_support      = "enable"

  # Explicit segmentation: do not auto-associate/propagate into a shared default table.
  default_route_table_association = "disable"
  default_route_table_propagation = "disable"

  tags = merge(local.base_tags, { Name = "${var.name_prefix}-tgw" })
}

# Named route tables for segmentation (hub / spokes / onprem).
resource "aws_ec2_transit_gateway_route_table" "this" {
  for_each = toset(var.route_table_names)

  transit_gateway_id = aws_ec2_transit_gateway.this.id
  tags               = merge(local.base_tags, { Name = "${var.name_prefix}-tgw-rt-${each.key}" })
}

# VPC attachments. appliance_mode for the inspection VPC keeps flow symmetry through the firewall.
resource "aws_ec2_transit_gateway_vpc_attachment" "this" {
  for_each = var.vpc_attachments

  transit_gateway_id = aws_ec2_transit_gateway.this.id
  vpc_id             = each.value.vpc_id
  subnet_ids         = each.value.subnet_ids

  appliance_mode_support = contains(var.appliance_mode_attachments, each.key) ? "enable" : "disable"
  dns_support            = "enable"

  # Manage association/propagation ourselves (resources below), not via the attachment.
  transit_gateway_default_route_table_association = false
  transit_gateway_default_route_table_propagation = false

  tags = merge(local.base_tags, { Name = "${var.name_prefix}-tgwattach-${each.key}" })
}

# ASSOCIATION: which route table an attachment uses to make forwarding decisions.
resource "aws_ec2_transit_gateway_route_table_association" "this" {
  for_each = var.vpc_attachments

  transit_gateway_attachment_id  = aws_ec2_transit_gateway_vpc_attachment.this[each.key].id
  transit_gateway_route_table_id = aws_ec2_transit_gateway_route_table.this[each.value.associate_to].id
}

# PROPAGATION: which route tables learn this attachment's VPC CIDRs.
resource "aws_ec2_transit_gateway_route_table_propagation" "this" {
  for_each = merge([
    for name, att in var.vpc_attachments : {
      for rt in att.propagate_to : "${name}-to-${rt}" => {
        attachment  = name
        route_table = rt
      }
    }
  ]...)

  transit_gateway_attachment_id  = aws_ec2_transit_gateway_vpc_attachment.this[each.value.attachment].id
  transit_gateway_route_table_id = aws_ec2_transit_gateway_route_table.this[each.value.route_table].id
}
