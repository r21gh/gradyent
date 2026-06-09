# Module: networking

Creates one private, tiered VPC (subnets per tier across AZs, route tables, NACLs). No internet gateway unless asked, so workloads stay private.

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
| [aws_internet_gateway.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/internet_gateway) | resource |
| [aws_network_acl.tier](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/network_acl) | resource |
| [aws_network_acl_rule.all_egress](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/network_acl_rule) | resource |
| [aws_network_acl_rule.established_ingress](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/network_acl_rule) | resource |
| [aws_network_acl_rule.intra_vpc_ingress](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/network_acl_rule) | resource |
| [aws_route_table.tier](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/route_table) | resource |
| [aws_route_table_association.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/route_table_association) | resource |
| [aws_subnet.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/subnet) | resource |
| [aws_vpc.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/vpc) | resource |

## Inputs

| Name | Description | Type | Default | Required |
|------|-------------|------|---------|:--------:|
| <a name="input_azs"></a> [azs](#input\_azs) | Availability Zones to spread subnets across (typically 3). | `list(string)` | n/a | yes |
| <a name="input_cidr_block"></a> [cidr\_block](#input\_cidr\_block) | Primary IPv4 CIDR for the VPC. Must not overlap on-prem or other VPCs. | `string` | n/a | yes |
| <a name="input_name"></a> [name](#input\_name) | Logical name of this VPC (e.g. "workload", "inspection", "shared-services"). | `string` | n/a | yes |
| <a name="input_name_prefix"></a> [name\_prefix](#input\_name\_prefix) | Org/env/region prefix applied to all resource names, e.g. "gradyent-prod-euw1". | `string` | n/a | yes |
| <a name="input_subnet_tiers"></a> [subnet\_tiers](#input\_subnet\_tiers) | Ordered list of subnet tier names. Each tier gets a dedicated CIDR block carved from the<br/>VPC, then one subnet per AZ inside that block. Order is significant and must stay stable<br/>(it determines each tier's CIDR) - append new tiers, never reorder.<br/>Example: ["workload", "data", "tgw", "firewall"]. | `list(string)` | n/a | yes |
| <a name="input_az_newbits"></a> [az\_newbits](#input\_az\_newbits) | Bits added to a tier block to carve per-AZ subnets. /20 + 2 => /22 subnets (up to 2^2 AZs). | `number` | `2` | no |
| <a name="input_create_internet_gateway"></a> [create\_internet\_gateway](#input\_create\_internet\_gateway) | Whether to attach an Internet Gateway. MUST stay false for the workload VPC (no public internet for sensitive data). | `bool` | `false` | no |
| <a name="input_enable_dns_hostnames"></a> [enable\_dns\_hostnames](#input\_enable\_dns\_hostnames) | Enable DNS hostnames (required for interface VPC endpoints / PrivateLink). | `bool` | `true` | no |
| <a name="input_tags"></a> [tags](#input\_tags) | Tags merged onto every resource in this module. | `map(string)` | `{}` | no |
| <a name="input_tier_newbits"></a> [tier\_newbits](#input\_tier\_newbits) | Bits added to the VPC prefix to carve per-tier blocks. /16 + 4 => /20 tier blocks (up to 2^4 tiers). | `number` | `4` | no |

## Outputs

| Name | Description |
|------|-------------|
| <a name="output_internet_gateway_id"></a> [internet\_gateway\_id](#output\_internet\_gateway\_id) | IGW ID if created, else null. |
| <a name="output_route_table_ids_by_tier"></a> [route\_table\_ids\_by\_tier](#output\_route\_table\_ids\_by\_tier) | Map of tier name => route table ID (caller adds TGW/NFW/endpoint routes). |
| <a name="output_subnet_ids_by_tier"></a> [subnet\_ids\_by\_tier](#output\_subnet\_ids\_by\_tier) | Map of tier name => list of subnet IDs across AZs. |
| <a name="output_vpc_cidr_block"></a> [vpc\_cidr\_block](#output\_vpc\_cidr\_block) | Primary CIDR of the VPC. |
| <a name="output_vpc_id"></a> [vpc\_id](#output\_vpc\_id) | ID of the created VPC. |
<!-- END_TF_DOCS -->
