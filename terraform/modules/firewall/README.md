# Module: firewall

AWS Network Firewall for centralized, default-deny egress inspection (domain allow-list) with alert and flow logging.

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
| [aws_cloudwatch_log_group.fw](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/cloudwatch_log_group) | resource |
| [aws_networkfirewall_firewall.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/networkfirewall_firewall) | resource |
| [aws_networkfirewall_firewall_policy.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/networkfirewall_firewall_policy) | resource |
| [aws_networkfirewall_logging_configuration.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/networkfirewall_logging_configuration) | resource |
| [aws_networkfirewall_rule_group.domain_allowlist](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/networkfirewall_rule_group) | resource |

## Inputs

| Name | Description | Type | Default | Required |
|------|-------------|------|---------|:--------:|
| <a name="input_home_net_cidrs"></a> [home\_net\_cidrs](#input\_home\_net\_cidrs) | CIDRs treated as the protected "home" network (the region's VPC supernet + on-prem). | `list(string)` | n/a | yes |
| <a name="input_name_prefix"></a> [name\_prefix](#input\_name\_prefix) | Org/env/region prefix for resource names. | `string` | n/a | yes |
| <a name="input_subnet_ids"></a> [subnet\_ids](#input\_subnet\_ids) | Firewall subnets, one per AZ (dedicated /28+ subnets in the inspection VPC). | `list(string)` | n/a | yes |
| <a name="input_vpc_id"></a> [vpc\_id](#input\_vpc\_id) | Inspection VPC the firewall lives in. | `string` | n/a | yes |
| <a name="input_allowed_egress_domains"></a> [allowed\_egress\_domains](#input\_allowed\_egress\_domains) | FQDN allow-list for outbound traffic. Everything else is dropped (default-deny egress).<br/>Use a leading dot for wildcard subdomains, e.g. ".amazonaws.com", ".pypi.org". | `list(string)` | <pre>[<br/>  ".amazonaws.com",<br/>  ".pypi.org",<br/>  ".pythonhosted.org",<br/>  ".docker.io",<br/>  ".ghcr.io"<br/>]</pre> | no |
| <a name="input_log_kms_key_arn"></a> [log\_kms\_key\_arn](#input\_log\_kms\_key\_arn) | KMS key ARN for encrypting firewall logs. | `string` | `null` | no |
| <a name="input_log_retention_days"></a> [log\_retention\_days](#input\_log\_retention\_days) | CloudWatch retention for firewall alert/flow logs. | `number` | `90` | no |
| <a name="input_tags"></a> [tags](#input\_tags) | Tags merged onto every resource. | `map(string)` | `{}` | no |

## Outputs

| Name | Description |
|------|-------------|
| <a name="output_firewall_arn"></a> [firewall\_arn](#output\_firewall\_arn) | ARN of the Network Firewall. |
| <a name="output_firewall_endpoint_ids_by_az"></a> [firewall\_endpoint\_ids\_by\_az](#output\_firewall\_endpoint\_ids\_by\_az) | Map of AZ => firewall sync-state VPC endpoint ID. |
| <a name="output_firewall_id"></a> [firewall\_id](#output\_firewall\_id) | ID of the Network Firewall. |
<!-- END_TF_DOCS -->
