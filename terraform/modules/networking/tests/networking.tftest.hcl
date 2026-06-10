# Offline unit tests. A mock AWS provider means `terraform test` needs no credentials and
# makes no API calls - it exercises the module's logic (CIDR math, validations, defaults).

mock_provider "aws" {}

variables {
  name         = "workload"
  name_prefix  = "test-euw1"
  cidr_block   = "10.10.0.0/16"
  azs          = ["eu-west-1a", "eu-west-1b", "eu-west-1c"]
  subnet_tiers = ["workload", "data", "tgw"]
}

# Each tier gets its own /20 block; each AZ a /22 inside it. Verify the allocation is
# deterministic and non-overlapping.
run "subnet_cidrs_are_correct" {
  command = plan

  assert {
    condition     = aws_subnet.this["workload-eu-west-1a"].cidr_block == "10.10.0.0/22"
    error_message = "workload AZ-a subnet should be the first /22 of the first /20 block"
  }
  assert {
    condition     = aws_subnet.this["data-eu-west-1a"].cidr_block == "10.10.16.0/22"
    error_message = "data tier should occupy the second /20 block (10.10.16.0/20)"
  }
  assert {
    condition     = aws_subnet.this["tgw-eu-west-1c"].cidr_block == "10.10.40.0/22"
    error_message = "tgw tier AZ-c subnet CIDR is wrong"
  }
}

run "subnets_are_private" {
  command = plan
  assert {
    condition     = alltrue([for s in values(aws_subnet.this) : s.map_public_ip_on_launch == false])
    error_message = "no subnet may auto-assign public IPs"
  }
}

run "no_internet_gateway_by_default" {
  command = plan
  assert {
    condition     = length(aws_internet_gateway.this) == 0
    error_message = "the workload VPC must not create an Internet Gateway"
  }
}

# Input validation guards.
run "rejects_single_az" {
  command = plan
  variables {
    azs = ["eu-west-1a"]
  }
  expect_failures = [var.azs]
}

run "rejects_invalid_cidr" {
  command = plan
  variables {
    cidr_block = "not-a-cidr"
  }
  expect_failures = [var.cidr_block]
}
