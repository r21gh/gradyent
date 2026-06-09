output "health_check_id" {
  description = "ID of the primary endpoint health check."
  value       = aws_route53_health_check.primary.id
}
