# Offline unit tests for the Transit Gateway module.

mock_provider "aws" {}

variables {
  name_prefix       = "test-euw1"
  amazon_side_asn   = 64513
  route_table_names = ["hub", "spokes", "onprem"]
}

run "ecmp_and_explicit_segmentation" {
  command = plan

  assert {
    condition     = aws_ec2_transit_gateway.this.vpn_ecmp_support == "enable"
    error_message = "ECMP must be enabled for active/active VPN during DX failover"
  }
  assert {
    condition     = aws_ec2_transit_gateway.this.default_route_table_association == "disable"
    error_message = "default route-table association must be disabled (we segment explicitly)"
  }
  assert {
    condition     = length(aws_ec2_transit_gateway_route_table.this) == 3
    error_message = "one route table per name (hub/spokes/onprem) must be created"
  }
}

run "rejects_non_private_asn" {
  command = plan
  variables {
    amazon_side_asn = 64511 # just below the 64512-65534 private range
  }
  expect_failures = [var.amazon_side_asn]
}
