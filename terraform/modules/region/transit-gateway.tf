# Transit Gateway hub and its segmentation.
#
# Association decides what an attachment can reach; propagation decides who can reach it.
# Workload and shared sit in the "spokes" table and cannot reach each other directly;
# their default route points at the inspection VPC so all egress and east-west traffic
# is firewalled. The inspection VPC sits in the "hub" table and sees everything.
module "tgw" {
  source            = "../transit-gateway"
  name_prefix       = var.name_prefix
  amazon_side_asn   = var.tgw_asn
  route_table_names = local.tgw_route_tables

  vpc_attachments = {
    workload = {
      vpc_id       = module.vpcs["workload"].vpc_id
      subnet_ids   = module.vpcs["workload"].subnet_ids_by_tier["tgw"]
      associate_to = "spokes"
      propagate_to = local.spoke_propagation
    }
    shared = {
      vpc_id       = module.vpcs["shared"].vpc_id
      subnet_ids   = module.vpcs["shared"].subnet_ids_by_tier["tgw"]
      associate_to = "spokes"
      propagate_to = local.spoke_propagation
    }
    inspection = {
      vpc_id       = module.vpcs["inspection"].vpc_id
      subnet_ids   = module.vpcs["inspection"].subnet_ids_by_tier["tgw"]
      associate_to = "hub"
      propagate_to = ["hub"]
    }
  }
  appliance_mode_attachments = ["inspection"]
  tags                       = local.tags
}

# Send the spokes' default route to the inspection VPC so egress is always inspected.
resource "aws_ec2_transit_gateway_route" "spokes_default_to_inspection" {
  destination_cidr_block         = "0.0.0.0/0"
  transit_gateway_route_table_id = module.tgw.route_table_ids["spokes"]
  transit_gateway_attachment_id  = module.tgw.vpc_attachment_ids["inspection"]
}
