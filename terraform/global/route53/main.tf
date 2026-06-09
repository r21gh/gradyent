# Health check against the primary endpoint.
resource "aws_route53_health_check" "primary" {
  ip_address        = var.primary_endpoint_ip
  port              = 443
  type              = "HTTPS"
  resource_path     = local.health_check_path
  failure_threshold = local.health_check_failures
  request_interval  = local.health_check_interval
  tags              = { Name = local.primary_set_id }
}

# Primary failover record, served while the health check passes.
resource "aws_route53_record" "primary" {
  zone_id        = var.hosted_zone_id
  name           = var.app_fqdn
  type           = "CNAME"
  ttl            = local.record_ttl
  set_identifier = local.primary_set_id
  records        = [var.primary_record_target]

  failover_routing_policy {
    type = "PRIMARY"
  }
  health_check_id = aws_route53_health_check.primary.id
}

# Secondary failover record, served when the primary health check fails.
resource "aws_route53_record" "secondary" {
  zone_id        = var.hosted_zone_id
  name           = var.app_fqdn
  type           = "CNAME"
  ttl            = local.record_ttl
  set_identifier = local.dr_set_id
  records        = [var.dr_record_target]

  failover_routing_policy {
    type = "SECONDARY"
  }
}
