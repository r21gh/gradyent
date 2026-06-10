# Offline unit tests for the VPN module (mock provider, no credentials needed).

mock_provider "aws" {}

variables {
  name_prefix              = "test-euw1"
  transit_gateway_id       = "tgw-0123456789abcdef0"
  associate_route_table_id = "tgw-rtb-0123456789abcdef0"
  customer_gateways = {
    router-a = {
      ip_address          = "203.0.113.10"
      bgp_asn             = 65000
      tunnel1_inside_cidr = "169.254.10.0/30"
      tunnel2_inside_cidr = "169.254.10.4/30"
    }
    router-b = {
      ip_address          = "203.0.113.11"
      bgp_asn             = 65000
      tunnel1_inside_cidr = "169.254.10.8/30"
      tunnel2_inside_cidr = "169.254.10.12/30"
    }
  }
}

# Two devices, two connections, four tunnels, BGP (dynamic) routing, strong crypto by default.
run "four_tunnels_with_strong_crypto" {
  command = plan

  assert {
    condition     = output.tunnel_count == 4
    error_message = "two connections must yield four tunnels"
  }
  assert {
    condition     = aws_vpn_connection.this["router-a"].static_routes_only == false
    error_message = "routing must be dynamic (BGP), not static"
  }
  assert {
    condition     = contains(aws_vpn_connection.this["router-a"].tunnel1_ike_versions, "ikev2")
    error_message = "IKEv2 must be the negotiated IKE version"
  }
  assert {
    condition     = contains(aws_vpn_connection.this["router-a"].tunnel1_phase1_encryption_algorithms, "AES256-GCM-16")
    error_message = "phase-1 encryption must be AES-256-GCM by default"
  }
}

# At least two customer gateways are required (survive a single on-prem device failure).
run "requires_two_devices" {
  command = plan
  variables {
    customer_gateways = {
      only = {
        ip_address          = "203.0.113.10"
        bgp_asn             = 65000
        tunnel1_inside_cidr = "169.254.10.0/30"
        tunnel2_inside_cidr = "169.254.10.4/30"
      }
    }
  }
  expect_failures = [var.customer_gateways]
}

# Tunnel inside CIDRs must come from the link-local APIPA range.
run "rejects_non_apipa_tunnel_cidr" {
  command = plan
  variables {
    customer_gateways = {
      router-a = {
        ip_address          = "203.0.113.10"
        bgp_asn             = 65000
        tunnel1_inside_cidr = "10.0.0.0/30"
        tunnel2_inside_cidr = "169.254.10.4/30"
      }
      router-b = {
        ip_address          = "203.0.113.11"
        bgp_asn             = 65000
        tunnel1_inside_cidr = "169.254.10.8/30"
        tunnel2_inside_cidr = "169.254.10.12/30"
      }
    }
  }
  expect_failures = [var.customer_gateways]
}
