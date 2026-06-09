# One customer-managed KMS key per data domain (see local.kms_keys).
module "kms" {
  source                 = "../kms"
  name_prefix            = var.name_prefix
  keys                   = local.kms_keys
  key_administrator_arns = var.key_administrator_arns
  key_user_arns          = var.key_user_arns
  tags                   = local.tags
}
