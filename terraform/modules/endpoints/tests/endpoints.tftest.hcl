# Offline unit tests for the endpoints module: conditional creation of the security group
# and the split between (free) gateway endpoints and interface endpoints.

mock_provider "aws" {}

variables {
  name_prefix         = "test-euw1"
  region              = "eu-west-1"
  vpc_id              = "vpc-0123456789abcdef0"
  subnet_ids          = ["subnet-a", "subnet-b", "subnet-c"]
  allowed_cidr_blocks = ["10.10.0.0/16", "10.11.0.0/16", "10.12.0.0/16"]
}

run "creates_gateway_and_interface_endpoints" {
  command = plan

  assert {
    condition     = length(aws_vpc_endpoint.gateway) == 2
    error_message = "S3 and DynamoDB gateway endpoints must be created"
  }
  assert {
    condition     = length(aws_security_group.endpoints) == 1
    error_message = "an endpoint security group is created when interface endpoints exist"
  }
}

run "no_security_group_when_no_interface_endpoints" {
  command = plan
  variables {
    interface_services = []
  }
  assert {
    condition     = length(aws_security_group.endpoints) == 0
    error_message = "no security group should be created when there are no interface endpoints"
  }
  assert {
    condition     = length(aws_vpc_endpoint.interface) == 0
    error_message = "no interface endpoints should be created"
  }
}
