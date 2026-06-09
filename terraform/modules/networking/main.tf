################################################################################
# Networking module — one VPC with private, tiered subnets across AZs.
#
# Design intent:
#   * Private-by-default: no Internet Gateway unless explicitly requested (never for workload).
#   * Tiered subnets (e.g. workload / data / tgw / firewall) each in their own CIDR block,
#     spread across AZs, so segmentation (NACLs, route tables) is per-tier.
#   * Route tables and NACLs are created per tier; the caller wires TGW/firewall routes.
################################################################################

locals {
  # Deterministic, non-overlapping CIDRs:
  #   tier block  = cidrsubnet(vpc_cidr, tier_newbits, tier_index)
  #   az subnet   = cidrsubnet(tier_block, az_newbits, az_index)
  tier_index = { for i, t in var.subnet_tiers : t => i }

  # Flatten (tier, az) -> subnet definition for for_each.
  subnets = merge([
    for tier in var.subnet_tiers : {
      for az_idx, az in var.azs :
      "${tier}-${az}" => {
        tier = tier
        az   = az
        cidr_block = cidrsubnet(
          cidrsubnet(var.cidr_block, var.tier_newbits, local.tier_index[tier]),
          var.az_newbits,
          az_idx,
        )
      }
    }
  ]...)

  base_tags = merge(var.tags, {
    Module = "networking"
    VPC    = var.name
  })
}

resource "aws_vpc" "this" {
  cidr_block           = var.cidr_block
  enable_dns_support   = true
  enable_dns_hostnames = var.enable_dns_hostnames

  tags = merge(local.base_tags, { Name = "${var.name_prefix}-${var.name}-vpc" })
}

# Internet Gateway is OPT-IN. The workload VPC must never create one (see variable default).
resource "aws_internet_gateway" "this" {
  count  = var.create_internet_gateway ? 1 : 0
  vpc_id = aws_vpc.this.id
  tags   = merge(local.base_tags, { Name = "${var.name_prefix}-${var.name}-igw" })
}

resource "aws_subnet" "this" {
  for_each = local.subnets

  vpc_id            = aws_vpc.this.id
  availability_zone = each.value.az
  cidr_block        = each.value.cidr_block

  # Never auto-assign public IPs — sensitive workloads stay private.
  map_public_ip_on_launch = false

  tags = merge(local.base_tags, {
    Name = "${var.name_prefix}-${var.name}-${each.value.tier}-${each.value.az}"
    Tier = each.value.tier
  })
}

# One route table per tier; all AZ subnets of a tier share it. The caller adds TGW / NFW /
# endpoint routes from the env layer so this module stays free of connectivity assumptions.
resource "aws_route_table" "tier" {
  for_each = toset(var.subnet_tiers)

  vpc_id = aws_vpc.this.id
  tags   = merge(local.base_tags, { Name = "${var.name_prefix}-${var.name}-${each.key}-rt", Tier = each.key })
}

resource "aws_route_table_association" "this" {
  for_each = local.subnets

  subnet_id      = aws_subnet.this[each.key].id
  route_table_id = aws_route_table.tier[each.value.tier].id
}

# Per-tier Network ACL — stateless guardrail beneath the (stateful) security groups.
# Default posture: allow intra-VPC both ways + return traffic; deny is the implicit default.
# Tighten per tier in the env layer for stricter segmentation (e.g. data tier ingress).
resource "aws_network_acl" "tier" {
  for_each = toset(var.subnet_tiers)

  vpc_id     = aws_vpc.this.id
  subnet_ids = [for k, s in local.subnets : aws_subnet.this[k].id if s.tier == each.key]

  tags = merge(local.base_tags, { Name = "${var.name_prefix}-${var.name}-${each.key}-nacl", Tier = each.key })
}

resource "aws_network_acl_rule" "intra_vpc_ingress" {
  for_each = toset(var.subnet_tiers)

  network_acl_id = aws_network_acl.tier[each.key].id
  rule_number    = 100
  egress         = false
  protocol       = "-1"
  rule_action    = "allow"
  cidr_block     = var.cidr_block
}

resource "aws_network_acl_rule" "established_ingress" {
  for_each = toset(var.subnet_tiers)

  network_acl_id = aws_network_acl.tier[each.key].id
  rule_number    = 110
  egress         = false
  protocol       = "tcp"
  rule_action    = "allow"
  cidr_block     = "0.0.0.0/0"
  from_port      = 1024
  to_port        = 65535
}

resource "aws_network_acl_rule" "all_egress" {
  for_each = toset(var.subnet_tiers)

  network_acl_id = aws_network_acl.tier[each.key].id
  rule_number    = 100
  egress         = true
  protocol       = "-1"
  rule_action    = "allow"
  cidr_block     = "0.0.0.0/0"
}
