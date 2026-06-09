# PrivateLink access to AWS services, with no public internet path.
#
# Interface endpoints live in the shared-services VPC and are reachable from the whole
# region over the TGW. One thing to know: cross-VPC private-DNS resolution needs the
# endpoints' private hosted zones shared via Route 53 Resolver rules or a central PHZ.
# That belongs in a dedicated dns module and is out of scope here (flagged in docs).
module "endpoints" {
  source              = "../endpoints"
  name_prefix         = var.name_prefix
  region              = var.region
  vpc_id              = module.vpcs["shared"].vpc_id
  subnet_ids          = module.vpcs["shared"].subnet_ids_by_tier["endpoints"]
  route_table_ids     = [module.vpcs["shared"].route_table_ids_by_tier["endpoints"]]
  allowed_cidr_blocks = [var.region_supernet]
  tags                = local.tags
}

# Gateway endpoints do not cross a TGW, so the workload VPC keeps its own (free) ones.
resource "aws_vpc_endpoint" "workload_gateway" {
  for_each = toset(local.workload_gateway_services)

  vpc_id            = module.vpcs["workload"].vpc_id
  service_name      = "com.amazonaws.${var.region}.${each.key}"
  vpc_endpoint_type = "Gateway"
  route_table_ids = [
    module.vpcs["workload"].route_table_ids_by_tier["workload"],
    module.vpcs["workload"].route_table_ids_by_tier["data"],
  ]
  tags = merge(local.tags, { Name = "${var.name_prefix}-workload-vpce-${each.key}" })
}
