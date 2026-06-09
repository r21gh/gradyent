################################################################################
# VPC Endpoints (PrivateLink) — AWS service access with NO public internet path.
#
#   * Gateway endpoints (S3, DynamoDB): free, attached to route tables.
#   * Interface endpoints: ENIs in private subnets, private DNS on, locked to 443 from the
#     VPC supernet only. Centralized in the shared-services VPC and reachable from spokes
#     over the TGW to avoid duplicating endpoints per VPC (cost optimization).
################################################################################

locals {
  base_tags = merge(var.tags, { Module = "endpoints" })
}

# Security group: only 443 inbound from the allowed CIDRs; no broad egress.
# Created only when there are interface endpoints to protect.
resource "aws_security_group" "endpoints" {
  count       = length(var.interface_services) > 0 ? 1 : 0
  name        = "${var.name_prefix}-vpce-sg"
  description = "Allow HTTPS to interface VPC endpoints from in-VPC clients only."
  vpc_id      = var.vpc_id

  ingress {
    description = "HTTPS from allowed CIDRs"
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = var.allowed_cidr_blocks
  }

  egress {
    description = "Responses only"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = var.allowed_cidr_blocks
  }

  tags = merge(local.base_tags, { Name = "${var.name_prefix}-vpce-sg" })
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
