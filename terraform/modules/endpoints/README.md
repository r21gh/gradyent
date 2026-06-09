# Module: endpoints

PrivateLink access to AWS services with no public internet path: interface endpoints behind a tight security group, plus the free S3/DynamoDB gateway endpoints.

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
| [aws_security_group.endpoints](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/security_group) | resource |
| [aws_vpc_endpoint.gateway](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/vpc_endpoint) | resource |
| [aws_vpc_endpoint.interface](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/vpc_endpoint) | resource |
| [aws_vpc_security_group_egress_rule.responses](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/vpc_security_group_egress_rule) | resource |
| [aws_vpc_security_group_ingress_rule.https](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/vpc_security_group_ingress_rule) | resource |

## Inputs

| Name | Description | Type | Default | Required |
|------|-------------|------|---------|:--------:|
| <a name="input_allowed_cidr_blocks"></a> [allowed\_cidr\_blocks](#input\_allowed\_cidr\_blocks) | CIDRs allowed to reach the interface endpoints on 443 (e.g. the region's VPC supernet). | `list(string)` | n/a | yes |
| <a name="input_name_prefix"></a> [name\_prefix](#input\_name\_prefix) | Org/env/region prefix for resource names. | `string` | n/a | yes |
| <a name="input_region"></a> [region](#input\_region) | AWS region (used to build service names, e.g. com.amazonaws.<region>.s3). | `string` | n/a | yes |
| <a name="input_subnet_ids"></a> [subnet\_ids](#input\_subnet\_ids) | Subnets (one per AZ) for interface endpoint ENIs. | `list(string)` | n/a | yes |
| <a name="input_vpc_id"></a> [vpc\_id](#input\_vpc\_id) | VPC in which to create the endpoints (typically the shared-services VPC). | `string` | n/a | yes |
| <a name="input_endpoint_policy_json"></a> [endpoint\_policy\_json](#input\_endpoint\_policy\_json) | Optional restrictive endpoint policy (JSON) applied to interface endpoints. Null = default full access scoped by SG/IAM. | `string` | `null` | no |
| <a name="input_gateway_services"></a> [gateway\_services](#input\_gateway\_services) | Service names for GATEWAY endpoints (free). S3 + DynamoDB. | `list(string)` | <pre>[<br/>  "s3",<br/>  "dynamodb"<br/>]</pre> | no |
| <a name="input_interface_services"></a> [interface\_services](#input\_interface\_services) | Short service names to create INTERFACE endpoints for (PrivateLink). Defaults cover the<br/>services an EKS/ML workload needs without any internet path. | `list(string)` | <pre>[<br/>  "ecr.api",<br/>  "ecr.dkr",<br/>  "sts",<br/>  "kms",<br/>  "logs",<br/>  "monitoring",<br/>  "ssm",<br/>  "ssmmessages",<br/>  "ec2messages",<br/>  "secretsmanager",<br/>  "elasticloadbalancing"<br/>]</pre> | no |
| <a name="input_route_table_ids"></a> [route\_table\_ids](#input\_route\_table\_ids) | Route table IDs to attach GATEWAY endpoints (S3/DynamoDB) to. | `list(string)` | `[]` | no |
| <a name="input_tags"></a> [tags](#input\_tags) | Tags merged onto every resource. | `map(string)` | `{}` | no |

## Outputs

| Name | Description |
|------|-------------|
| <a name="output_gateway_endpoint_ids"></a> [gateway\_endpoint\_ids](#output\_gateway\_endpoint\_ids) | Map of service => gateway endpoint ID. |
| <a name="output_interface_endpoint_ids"></a> [interface\_endpoint\_ids](#output\_interface\_endpoint\_ids) | Map of service => interface endpoint ID. |
| <a name="output_security_group_id"></a> [security\_group\_id](#output\_security\_group\_id) | Security group protecting the interface endpoints (null if none created). |
<!-- END_TF_DOCS -->
