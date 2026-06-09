# Module: region

Composition module that assembles the whole per-region fabric (VPCs, KMS, TGW, endpoints, firewall, VPN, observability) so each environment is a thin call.

<!-- BEGIN_TF_DOCS -->
## Requirements

| Name | Version |
|------|---------|
| <a name="requirement_terraform"></a> [terraform](#requirement\_terraform) | >= 1.10.0 |
| <a name="requirement_aws"></a> [aws](#requirement\_aws) | ~> 6.0 |

## Providers

| Name | Version |
|------|---------|
| <a name="provider_aws"></a> [aws](#provider\_aws) | 6.49.0 |

## Modules

| Name | Source | Version |
|------|--------|---------|
| <a name="module_endpoints"></a> [endpoints](#module\_endpoints) | ../endpoints | n/a |
| <a name="module_firewall"></a> [firewall](#module\_firewall) | ../firewall | n/a |
| <a name="module_kms"></a> [kms](#module\_kms) | ../kms | n/a |
| <a name="module_observability"></a> [observability](#module\_observability) | ../observability | n/a |
| <a name="module_security"></a> [security](#module\_security) | ../security | n/a |
| <a name="module_tgw"></a> [tgw](#module\_tgw) | ../transit-gateway | n/a |
| <a name="module_vpcs"></a> [vpcs](#module\_vpcs) | ../networking | n/a |
| <a name="module_vpn"></a> [vpn](#module\_vpn) | ../vpn | n/a |

## Resources

| Name | Type |
|------|------|
| [aws_ec2_transit_gateway_route.spokes_default_to_inspection](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/ec2_transit_gateway_route) | resource |
| [aws_vpc_endpoint.workload_gateway](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/vpc_endpoint) | resource |

## Inputs

| Name | Description | Type | Default | Required |
|------|-------------|------|---------|:--------:|
| <a name="input_azs"></a> [azs](#input\_azs) | AZs to spread subnets across (3 recommended). | `list(string)` | n/a | yes |
| <a name="input_name_prefix"></a> [name\_prefix](#input\_name\_prefix) | Org/env/region prefix, e.g. "gradyent-prod-euw1". | `string` | n/a | yes |
| <a name="input_onprem_cidr"></a> [onprem\_cidr](#input\_onprem\_cidr) | On-prem CIDR - part of firewall HOME\_NET. | `string` | n/a | yes |
| <a name="input_region"></a> [region](#input\_region) | AWS region for this stack. | `string` | n/a | yes |
| <a name="input_region_supernet"></a> [region\_supernet](#input\_region\_supernet) | Supernet covering all VPCs in this region (e.g. 10.10.0.0/14) - used for endpoint SG + firewall HOME\_NET. | `string` | n/a | yes |
| <a name="input_tgw_asn"></a> [tgw\_asn](#input\_tgw\_asn) | Amazon-side ASN for this region's Transit Gateway. | `number` | n/a | yes |
| <a name="input_vpc_cidrs"></a> [vpc\_cidrs](#input\_vpc\_cidrs) | CIDRs for the three spoke VPCs in this region. | <pre>object({<br/>    workload   = string<br/>    inspection = string<br/>    shared     = string<br/>  })</pre> | n/a | yes |
| <a name="input_alarm_subscriptions"></a> [alarm\_subscriptions](#input\_alarm\_subscriptions) | SNS alarm subscriptions, e.g. { email = "netops@gradyent.com" }. | `map(string)` | `{}` | no |
| <a name="input_customer_gateways"></a> [customer\_gateways](#input\_customer\_gateways) | On-prem VPN endpoints terminating in THIS region (>=2 for device redundancy, or {} to skip<br/>VPN in this region). Shape matches modules/vpn - see that module for field docs. | <pre>map(object({<br/>    ip_address             = string<br/>    bgp_asn                = number<br/>    tunnel1_inside_cidr    = string<br/>    tunnel2_inside_cidr    = string<br/>    tunnel1_psk_secret_arn = optional(string)<br/>    tunnel2_psk_secret_arn = optional(string)<br/>  }))</pre> | `{}` | no |
| <a name="input_dx_connection_id"></a> [dx\_connection\_id](#input\_dx\_connection\_id) | DX connection ID to alarm on in this region (null in DR if DX terminates only in primary). | `string` | `null` | no |
| <a name="input_key_administrator_arns"></a> [key\_administrator\_arns](#input\_key\_administrator\_arns) | IAM principals that administer KMS keys. | `list(string)` | `[]` | no |
| <a name="input_key_user_arns"></a> [key\_user\_arns](#input\_key\_user\_arns) | IAM principals that use KMS keys. | `list(string)` | `[]` | no |
| <a name="input_manage_account_baseline"></a> [manage\_account\_baseline](#input\_manage\_account\_baseline) | Set true in the primary region only, to own the account-global security controls (CloudTrail, S3 account public access block, IAM password policy). | `bool` | `false` | no |
| <a name="input_tags"></a> [tags](#input\_tags) | Base tags. | `map(string)` | `{}` | no |

## Outputs

| Name | Description |
|------|-------------|
| <a name="output_kms_key_arns"></a> [kms\_key\_arns](#output\_kms\_key\_arns) | KMS CMK ARNs by domain. |
| <a name="output_sns_alarm_topic_arn"></a> [sns\_alarm\_topic\_arn](#output\_sns\_alarm\_topic\_arn) | SNS topic for network alarms. |
| <a name="output_tgw_route_table_ids"></a> [tgw\_route\_table\_ids](#output\_tgw\_route\_table\_ids) | TGW route-table IDs by name (hub/spokes/onprem). |
| <a name="output_transit_gateway_arn"></a> [transit\_gateway\_arn](#output\_transit\_gateway\_arn) | TGW ARN. |
| <a name="output_transit_gateway_id"></a> [transit\_gateway\_id](#output\_transit\_gateway\_id) | TGW ID (for DX Gateway association + cross-region peering). |
| <a name="output_vpc_ids"></a> [vpc\_ids](#output\_vpc\_ids) | Map of spoke VPC IDs. |
| <a name="output_vpn_connection_ids"></a> [vpn\_connection\_ids](#output\_vpn\_connection\_ids) | VPN connection IDs by device (empty if no VPN in this region). |
| <a name="output_vpn_tunnel_outside_addresses"></a> [vpn\_tunnel\_outside\_addresses](#output\_vpn\_tunnel\_outside\_addresses) | AWS-side tunnel public IPs by device (for on-prem config). |
| <a name="output_workload_private_subnet_ids"></a> [workload\_private\_subnet\_ids](#output\_workload\_private\_subnet\_ids) | Workload-tier private subnets (for EKS). |
<!-- END_TF_DOCS -->
