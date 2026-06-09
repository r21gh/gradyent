# Module: kms

Customer-managed KMS keys, one per data domain, with admin/user separation, rotation, and correct service permissions for grants and direct key-policy use.

<!-- BEGIN_TF_DOCS -->
## Requirements

| Name | Version |
|------|---------|
| <a name="requirement_terraform"></a> [terraform](#requirement\_terraform) | >= 1.10.0 |
| <a name="requirement_aws"></a> [aws](#requirement\_aws) | ~> 5.40 |

## Providers

| Name | Version |
|------|---------|
| <a name="provider_aws"></a> [aws](#provider\_aws) | 5.100.0 |

## Modules

No modules.

## Resources

| Name | Type |
|------|------|
| [aws_kms_alias.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/kms_alias) | resource |
| [aws_kms_key.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/kms_key) | resource |
| [aws_caller_identity.current](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/data-sources/caller_identity) | data source |
| [aws_iam_policy_document.key](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/data-sources/iam_policy_document) | data source |
| [aws_partition.current](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/data-sources/partition) | data source |

## Inputs

| Name | Description | Type | Default | Required |
|------|-------------|------|---------|:--------:|
| <a name="input_keys"></a> [keys](#input\_keys) | One customer-managed CMK per data domain, so blast radius and key policies stay isolated<br/>(for example "s3-data", "ebs", "rds", "logs", "eks-secrets").<br/><br/>Each entry:<br/>  description     : what the key protects.<br/>  grant\_services  : AWS resource services that use the key through KMS grants<br/>                    (s3, ebs/ec2, rds, eks). These set GrantIsForAWSResource = true.<br/>  policy\_services : services that need usage permission directly in the key policy<br/>                    rather than via a grant (CloudWatch Logs, VPC flow-log delivery). | <pre>map(object({<br/>    description     = string<br/>    grant_services  = optional(list(string), [])<br/>    policy_services = optional(list(string), [])<br/>  }))</pre> | n/a | yes |
| <a name="input_name_prefix"></a> [name\_prefix](#input\_name\_prefix) | Org/env/region prefix for resource names and key aliases. | `string` | n/a | yes |
| <a name="input_deletion_window_in_days"></a> [deletion\_window\_in\_days](#input\_deletion\_window\_in\_days) | Waiting period before a scheduled key deletion completes. | `number` | `30` | no |
| <a name="input_key_administrator_arns"></a> [key\_administrator\_arns](#input\_key\_administrator\_arns) | IAM principals allowed to ADMINISTER the keys (kept separate from users). | `list(string)` | `[]` | no |
| <a name="input_key_user_arns"></a> [key\_user\_arns](#input\_key\_user\_arns) | IAM principals allowed to USE the keys for encrypt/decrypt. | `list(string)` | `[]` | no |
| <a name="input_rotation_enabled"></a> [rotation\_enabled](#input\_rotation\_enabled) | Enable automatic annual key rotation (recommended on). | `bool` | `true` | no |
| <a name="input_tags"></a> [tags](#input\_tags) | Tags merged onto every resource. | `map(string)` | `{}` | no |

## Outputs

| Name | Description |
|------|-------------|
| <a name="output_alias_names"></a> [alias\_names](#output\_alias\_names) | Map of logical key name => alias. |
| <a name="output_key_arns"></a> [key\_arns](#output\_key\_arns) | Map of logical key name => KMS key ARN. |
| <a name="output_key_ids"></a> [key\_ids](#output\_key\_ids) | Map of logical key name => KMS key ID. |
<!-- END_TF_DOCS -->
