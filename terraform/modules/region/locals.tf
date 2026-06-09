# Central place for naming and the values reused across this module's files.
# Keeping these here means the resource files below stay short and read like a list of
# "what we build", not "how every string is spelled".

locals {
  # Tags every region-owned resource carries (on top of the provider's default_tags).
  tags = merge(var.tags, { Module = "region" })

  # ---- Spoke VPCs: name -> how it is subnetted -------------------------------
  # The workload VPC is fully private (no internet gateway). Each list entry becomes a
  # subnet tier with its own CIDR block and a subnet per AZ.
  spoke_vpcs = {
    workload   = { cidr = var.vpc_cidrs.workload, tiers = ["workload", "data", "tgw"] }
    inspection = { cidr = var.vpc_cidrs.inspection, tiers = ["firewall", "tgw"] }
    shared     = { cidr = var.vpc_cidrs.shared, tiers = ["endpoints", "tgw"] }
  }

  # Display names used in resource names (kept readable, not abbreviated).
  vpc_display_name = {
    workload   = "workload"
    inspection = "inspection"
    shared     = "shared-services"
  }

  # ---- Transit Gateway segmentation -----------------------------------------
  tgw_route_tables = ["hub", "spokes", "onprem"]

  # Spokes can reach on-prem and the inspection hub; they cannot reach each other directly.
  spoke_propagation = ["onprem", "hub"]

  # ---- KMS: one customer-managed key per data domain ------------------------
  # grant_services use the key through KMS grants; policy_services need it named directly
  # in the key policy (CloudWatch Logs and flow-log delivery do not use grants).
  kms_keys = {
    s3-data = { description = "S3 sensitive data", grant_services = ["s3.amazonaws.com"] }
    ebs     = { description = "EBS volumes", grant_services = ["ec2.amazonaws.com"] }
    rds     = { description = "RDS storage", grant_services = ["rds.amazonaws.com"] }
    logs = {
      description     = "CloudWatch Logs and the VPC flow-log archive"
      policy_services = ["logs.${var.region}.amazonaws.com", "delivery.logs.amazonaws.com"]
    }
    eks-secrets = { description = "EKS secrets envelope encryption" }
  }

  # ---- Endpoints ------------------------------------------------------------
  # Gateway endpoints do not traverse a TGW, so the workload VPC keeps its own (free) ones.
  workload_gateway_services = ["s3", "dynamodb"]

  # Every VPC, used for flow logs.
  all_vpc_ids = [for vpc in module.vpcs : vpc.vpc_id]
}
