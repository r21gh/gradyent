# Requester, in the primary region.
resource "aws_ec2_transit_gateway_peering_attachment" "this" {
  provider                = aws.primary
  transit_gateway_id      = data.terraform_remote_state.primary.outputs.transit_gateway_id
  peer_transit_gateway_id = data.terraform_remote_state.dr.outputs.transit_gateway_id
  peer_region             = local.dr_region
  tags                    = { Name = "${local.name_prefix}-tgw-peering-euw1-euc1" }
}

# Accepter, in the DR region.
resource "aws_ec2_transit_gateway_peering_attachment_accepter" "this" {
  provider                      = aws.dr
  transit_gateway_attachment_id = aws_ec2_transit_gateway_peering_attachment.this.id
  tags                          = { Name = "${local.name_prefix}-tgw-peering-accept" }
}

# Send the primary "spokes" route table to the DR supernet over the peering attachment.
resource "aws_ec2_transit_gateway_route" "primary_to_dr" {
  provider                       = aws.primary
  destination_cidr_block         = local.dr_supernet
  transit_gateway_route_table_id = data.terraform_remote_state.primary.outputs.tgw_route_table_ids["spokes"]
  transit_gateway_attachment_id  = aws_ec2_transit_gateway_peering_attachment_accepter.this.transit_gateway_attachment_id
}

# The symmetric DR -> primary route is added in the DR stack's TGW route table the same way.
# It is omitted here so each route table stays owned by a single stack.
