# Detective and audit controls (GuardDuty, Security Hub, Config, CloudTrail, EBS default
# encryption, account baseline). Regional controls run in both regions; the account-global
# ones are owned by the primary (manage_account_baseline).
module "security" {
  source                  = "../security"
  name_prefix             = var.name_prefix
  region                  = var.region
  ebs_default_kms_key_arn = module.kms.key_arns["ebs"]
  manage_account_baseline = var.manage_account_baseline
  tags                    = local.tags
}
