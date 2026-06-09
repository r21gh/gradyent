output "sns_topic_arn" {
  description = "SNS topic ARN that alarms publish to."
  value       = aws_sns_topic.alarms.arn
}

output "flow_log_bucket" {
  description = "S3 bucket holding the VPC flow-log archive (null if flow logs disabled)."
  value       = try(aws_s3_bucket.flow_logs[0].bucket, null)
}

output "flow_log_group_name" {
  description = "CloudWatch log group for live flow-log query (null if disabled)."
  value       = try(aws_cloudwatch_log_group.flow_logs[0].name, null)
}

output "dashboard_name" {
  description = "Name of the CloudWatch dashboard."
  value       = aws_cloudwatch_dashboard.this.dashboard_name
}

output "composite_alarm_names" {
  description = "Composite alarm names (degraded / outage), for runbook references."
  value = {
    degraded = try(aws_cloudwatch_composite_alarm.degraded[0].alarm_name, null)
    outage   = try(aws_cloudwatch_composite_alarm.outage[0].alarm_name, null)
  }
}
