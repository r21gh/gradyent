################################################################################
# Region composition - the full per-region fabric, instantiated once per region.
#
#   3 spoke VPCs (workload / inspection / shared-services)
#     + KMS CMKs + Transit Gateway hub (segmented route tables)
#     + PrivateLink endpoints (shared VPC) + Network Firewall (inspection VPC)
#     + observability (flow logs, alarms, dashboard).
#
# Segmentation model on the TGW:
#   spokes RT  : workload + shared associate here; default route -> inspection (egress inspected).
#   hub RT     : inspection associates here; sees all spokes.
#   onprem RT  : DX/VPN attachments associate here (wired in the env/global layer).
################################################################################

terraform {
  required_version = ">= 1.10.0"
  required_providers {
    aws = { source = "hashicorp/aws", version = "~> 5.40" }
  }
}

# ---------------------------------------------------------------------------
# Spoke VPCs
# ---------------------------------------------------------------------------
module "vpc_workload" {
  source       = "../networking"
  name         = "workload"
  name_prefix  = var.name_prefix
  cidr_block   = var.vpc_cidrs.workload
  azs          = var.azs
  subnet_tiers = ["workload", "data", "tgw"] # no IGW -> fully private
  tags         = var.tags
}

module "vpc_inspection" {
  source       = "../networking"
  name         = "inspection"
  name_prefix  = var.name_prefix
  cidr_block   = var.vpc_cidrs.inspection
  azs          = var.azs
  subnet_tiers = ["firewall", "tgw"]
  tags         = var.tags
}

module "vpc_shared" {
  source       = "../networking"
  name         = "shared-services"
  name_prefix  = var.name_prefix
  cidr_block   = var.vpc_cidrs.shared
  azs          = var.azs
  subnet_tiers = ["endpoints", "tgw"]
  tags         = var.tags
}

# ---------------------------------------------------------------------------
# KMS - one CMK per data domain
# ---------------------------------------------------------------------------
module "kms" {
  source      = "../kms"
  name_prefix = var.name_prefix
  keys = {
    s3-data = { description = "S3 sensitive data", grant_services = ["s3.amazonaws.com"] }
    ebs     = { description = "EBS volumes", grant_services = ["ec2.amazonaws.com"] }
    rds     = { description = "RDS storage", grant_services = ["rds.amazonaws.com"] }
    logs = {
      description = "CloudWatch Logs and the VPC flow-log archive"
      # CloudWatch Logs and flow-log delivery use the key directly, not through a grant.
      policy_services = ["logs.${var.region}.amazonaws.com", "delivery.logs.amazonaws.com"]
    }
    eks-secrets = { description = "EKS secrets envelope encryption" }
  }
  key_administrator_arns = var.key_administrator_arns
  key_user_arns          = var.key_user_arns
  tags                   = var.tags
}

# ---------------------------------------------------------------------------
# Transit Gateway hub + segmentation
# ---------------------------------------------------------------------------
module "tgw" {
  source            = "../transit-gateway"
  name_prefix       = var.name_prefix
  amazon_side_asn   = var.tgw_asn
  route_table_names = ["hub", "spokes", "onprem"]

  vpc_attachments = {
    workload = {
      vpc_id       = module.vpc_workload.vpc_id
      subnet_ids   = module.vpc_workload.subnet_ids_by_tier["tgw"]
      associate_to = "spokes"
      propagate_to = ["onprem", "hub"]
    }
    shared = {
      vpc_id       = module.vpc_shared.vpc_id
      subnet_ids   = module.vpc_shared.subnet_ids_by_tier["tgw"]
      associate_to = "spokes"
      propagate_to = ["onprem", "hub"]
    }
    inspection = {
      vpc_id       = module.vpc_inspection.vpc_id
      subnet_ids   = module.vpc_inspection.subnet_ids_by_tier["tgw"]
      associate_to = "hub"
      propagate_to = ["hub"]
    }
  }
  appliance_mode_attachments = ["inspection"]
  tags                       = var.tags
}

# Default route in the spokes table -> inspection VPC, so all egress/east-west is firewalled.
resource "aws_ec2_transit_gateway_route" "spokes_default_to_inspection" {
  destination_cidr_block         = "0.0.0.0/0"
  transit_gateway_route_table_id = module.tgw.route_table_ids["spokes"]
  transit_gateway_attachment_id  = module.tgw.vpc_attachment_ids["inspection"]
}

# ---------------------------------------------------------------------------
# PrivateLink endpoints (centralized in shared-services VPC)
# ---------------------------------------------------------------------------
module "endpoints" {
  source          = "../endpoints"
  name_prefix     = var.name_prefix
  region          = var.region
  vpc_id          = module.vpc_shared.vpc_id
  subnet_ids      = module.vpc_shared.subnet_ids_by_tier["endpoints"]
  route_table_ids = [module.vpc_shared.route_table_ids_by_tier["endpoints"]]
  # Interface endpoints are reachable from the whole region supernet (spokes reach them over
  # the TGW). NOTE: cross-VPC private-DNS resolution requires sharing the endpoints' private
  # hosted zones via Route 53 Resolver rules / a central PHZ - wire that in a dns module
  # (out of scope here; flagged in docs). Gateway S3/DynamoDB endpoints do NOT cross the TGW,
  # so the workload VPC gets its own (free) gateway endpoints below.
  allowed_cidr_blocks = [var.region_supernet]
  tags                = var.tags
}

# Free gateway endpoints local to the workload VPC (gateway endpoints never traverse a TGW).
resource "aws_vpc_endpoint" "workload_gateway" {
  for_each = toset(["s3", "dynamodb"])

  vpc_id            = module.vpc_workload.vpc_id
  service_name      = "com.amazonaws.${var.region}.${each.key}"
  vpc_endpoint_type = "Gateway"
  route_table_ids = [
    module.vpc_workload.route_table_ids_by_tier["workload"],
    module.vpc_workload.route_table_ids_by_tier["data"],
  ]
  tags = merge(var.tags, { Name = "${var.name_prefix}-workload-vpce-${each.key}" })
}

# ---------------------------------------------------------------------------
# Network Firewall (inspection VPC)
# ---------------------------------------------------------------------------
module "firewall" {
  source          = "../firewall"
  name_prefix     = var.name_prefix
  vpc_id          = module.vpc_inspection.vpc_id
  subnet_ids      = module.vpc_inspection.subnet_ids_by_tier["firewall"]
  home_net_cidrs  = [var.region_supernet, var.onprem_cidr]
  log_kms_key_arn = module.kms.key_arns["logs"]
  tags            = var.tags
}

# ---------------------------------------------------------------------------
# Site-to-Site VPN - failover path (regional). Skipped when customer_gateways = {}.
# ---------------------------------------------------------------------------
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
  tags = var.tags
}

# ---------------------------------------------------------------------------
# Observability (flow logs, alarms, dashboard) - includes VPN + DX composite.
# ---------------------------------------------------------------------------
module "observability" {
  source              = "../observability"
  name_prefix         = var.name_prefix
  region              = var.region
  flow_log_vpc_ids    = [module.vpc_workload.vpc_id, module.vpc_inspection.vpc_id, module.vpc_shared.vpc_id]
  transit_gateway_id  = module.tgw.transit_gateway_id
  dx_connection_id    = var.dx_connection_id
  vpn_connections     = try(module.vpn[0].vpn_connection_ids, {})
  alarm_kms_key_arn   = module.kms.key_arns["logs"]
  alarm_subscriptions = var.alarm_subscriptions
  tags                = var.tags
}
