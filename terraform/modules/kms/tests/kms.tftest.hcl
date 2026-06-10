# Offline unit tests for the KMS module.

# The KMS key policy comes from an aws_iam_policy_document data source. The mock provider
# would otherwise return a random (non-JSON) string for it, so pin it to valid JSON.
mock_provider "aws" {
  mock_data "aws_iam_policy_document" {
    defaults = {
      json = "{\"Version\":\"2012-10-17\",\"Statement\":[]}"
    }
  }
}

variables {
  name_prefix = "test-euw1"
  keys = {
    s3-data = { description = "S3 sensitive data", grant_services = ["s3.amazonaws.com"] }
  }
}

run "rotation_on_and_alias_named" {
  command = plan

  assert {
    condition     = aws_kms_key.this["s3-data"].enable_key_rotation == true
    error_message = "key rotation must be enabled by default"
  }
  assert {
    condition     = aws_kms_alias.this["s3-data"].name == "alias/test-euw1-s3-data"
    error_message = "alias must follow the name_prefix convention"
  }
}

run "rejects_short_deletion_window" {
  command = plan
  variables {
    deletion_window_in_days = 3 # below the 7-30 day KMS range
  }
  expect_failures = [var.deletion_window_in_days]
}
