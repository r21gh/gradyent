# Make encryption the default for every new EBS volume in this region, using the data CMK.
# This is a regional setting, so it is applied in every region the module runs in.
resource "aws_ebs_encryption_by_default" "this" {
  enabled = true
}

resource "aws_ebs_default_kms_key" "this" {
  key_arn = var.ebs_default_kms_key_arn
}
