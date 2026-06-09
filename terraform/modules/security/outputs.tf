output "guardduty_detector_id" {
  description = "GuardDuty detector ID for this region."
  value       = aws_guardduty_detector.this.id
}

output "audit_kms_key_arn" {
  description = "ARN of the audit (CloudTrail/Config) CMK."
  value       = aws_kms_key.audit.arn
}

output "config_bucket" {
  description = "S3 bucket holding AWS Config snapshots."
  value       = aws_s3_bucket.config.bucket
}

output "cloudtrail_arn" {
  description = "CloudTrail ARN (null outside the primary region)."
  value       = try(aws_cloudtrail.this[0].arn, null)
}
