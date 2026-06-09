################################################################################
# global/route53 - health-checked DNS failover for the application endpoint.
#
# Primary = eu-west-1; on health-check failure, traffic shifts to eu-central-1 (DR).
# This is the app-traffic failover layer (the network/connectivity failover is BGP, see
# docs/design.md). Endpoints are placeholders - wire to the real ALB/NLB DNS names.
################################################################################

terraform {
  required_version = ">= 1.10.0"
  required_providers {
    aws = { source = "hashicorp/aws", version = "~> 5.40" }
  }

  backend "s3" {
    bucket       = "gradyent-tfstate-prod"
    key          = "network/global-route53/terraform.tfstate"
    region       = "eu-west-1"
    encrypt      = true
    kms_key_id   = "alias/gradyent-tfstate"
    use_lockfile = true
  }
}

provider "aws" {
  region = "eu-west-1"
  assume_role {
    role_arn = var.deploy_role_arn
  }
  default_tags {
    tags = { Environment = "prod", ManagedBy = "terraform", Stack = "global-route53" }
  }
}

variable "deploy_role_arn" {
  type = string
}
variable "hosted_zone_id" {
  description = "Existing Route 53 hosted zone ID."
  type        = string
}
variable "app_fqdn" {
  description = "FQDN clients use, e.g. ml.gradyent.internal."
  type        = string
}
variable "primary_endpoint_ip" {
  description = "Primary (eu-west-1) endpoint IP to health-check. Placeholder - use the real NLB/ALB."
  type        = string
}
variable "primary_record_target" {
  type = string
}
variable "dr_record_target" {
  type = string
}

# Health check against the primary endpoint.
resource "aws_route53_health_check" "primary" {
  ip_address        = var.primary_endpoint_ip
  port              = 443
  type              = "HTTPS"
  resource_path     = "/healthz"
  failure_threshold = 3
  request_interval  = 30
  tags              = { Name = "primary-euw1" }
}

# PRIMARY failover record - served while healthy.
resource "aws_route53_record" "primary" {
  zone_id        = var.hosted_zone_id
  name           = var.app_fqdn
  type           = "CNAME"
  ttl            = 60
  set_identifier = "primary-euw1"
  records        = [var.primary_record_target]

  failover_routing_policy {
    type = "PRIMARY"
  }
  health_check_id = aws_route53_health_check.primary.id
}

# SECONDARY failover record - served when the primary health check fails.
resource "aws_route53_record" "secondary" {
  zone_id        = var.hosted_zone_id
  name           = var.app_fqdn
  type           = "CNAME"
  ttl            = 60
  set_identifier = "dr-euc1"
  records        = [var.dr_record_target]

  failover_routing_policy {
    type = "SECONDARY"
  }
}

output "health_check_id" {
  value = aws_route53_health_check.primary.id
}
