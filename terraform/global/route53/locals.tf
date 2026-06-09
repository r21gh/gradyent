locals {
  stack = "global-route53"

  # Failover record identifiers, kept here so the resources read cleanly.
  primary_set_id = "primary-euw1"
  dr_set_id      = "dr-euc1"

  health_check_path     = "/healthz"
  health_check_interval = 30
  health_check_failures = 3
  record_ttl            = 60
}
