################################################################################
# VPC Endpoints (PrivateLink) - AWS service access with NO public internet path.
#
#   * Gateway endpoints (S3, DynamoDB): free, attached to route tables.
#   * Interface endpoints: ENIs in private subnets, private DNS on, locked to 443 from the
#     VPC supernet only. Centralized in the shared-services VPC and reachable from spokes
#     over the TGW to avoid duplicating endpoints per VPC (cost optimization).
################################################################################

locals {
  base_tags = merge(var.tags, { Module = "endpoints" })
}

# Security group for the interface endpoints. Only created when there are interface
# endpoints to protect. Rules live in their own resources (the current best practice) so
# each rule can be managed and audited on its own rather than as one in-line block.
resource "aws_security_group" "endpoints" {
  count       = length(var.interface_services) > 0 ? 1 : 0
  name        = "${var.name_prefix}-vpce-sg"
  description = "Allow HTTPS to interface VPC endpoints from in-VPC clients only."
  vpc_id      = var.vpc_id

  tags = merge(local.base_tags, { Name = "${var.name_prefix}-vpce-sg" })
}

# Inbound HTTPS, one rule per allowed CIDR.
resource "aws_vpc_security_group_ingress_rule" "https" {
  for_each = length(var.interface_services) > 0 ? toset(var.allowed_cidr_blocks) : toset([])

  security_group_id = aws_security_group.endpoints[0].id
  description       = "HTTPS from ${each.value}"
  cidr_ipv4         = each.value
  ip_protocol       = "tcp"
  from_port         = 443
  to_port           = 443
}

# Return traffic, scoped to the same client CIDRs (no open egress).
resource "aws_vpc_security_group_egress_rule" "responses" {
  for_each = length(var.interface_services) > 0 ? toset(var.allowed_cidr_blocks) : toset([])

  security_group_id = aws_security_group.endpoints[0].id
  description       = "Responses to ${each.value}"
  cidr_ipv4         = each.value
  ip_protocol       = "-1"
}

resource "aws_vpc_endpoint" "gateway" {
  # lifecycle note: gateway endpoints serve only their own VPC (they do NOT traverse a TGW).
  for_each = toset(var.gateway_services)

  vpc_id            = var.vpc_id
  service_name      = "com.amazonaws.${var.region}.${each.key}"
  vpc_endpoint_type = "Gateway"
  route_table_ids   = var.route_table_ids

  tags = merge(local.base_tags, { Name = "${var.name_prefix}-vpce-${each.key}" })
}

resource "aws_vpc_endpoint" "interface" {
  for_each = toset(var.interface_services)

  vpc_id              = var.vpc_id
  service_name        = "com.amazonaws.${var.region}.${each.key}"
  vpc_endpoint_type   = "Interface"
  subnet_ids          = var.subnet_ids
  security_group_ids  = [aws_security_group.endpoints[0].id]
  private_dns_enabled = true
  policy              = var.endpoint_policy_json

  tags = merge(local.base_tags, { Name = "${var.name_prefix}-vpce-${replace(each.key, ".", "-")}" })
}
