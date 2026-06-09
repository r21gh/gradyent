# Module: transit-gateway

The regional routing hub. Builds the Transit Gateway with ECMP and segmented route tables (hub / spokes / onprem), and attaches the spoke VPCs.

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
| [aws_ec2_transit_gateway.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/ec2_transit_gateway) | resource |
| [aws_ec2_transit_gateway_route_table.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/ec2_transit_gateway_route_table) | resource |
| [aws_ec2_transit_gateway_route_table_association.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/ec2_transit_gateway_route_table_association) | resource |
| [aws_ec2_transit_gateway_route_table_propagation.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/ec2_transit_gateway_route_table_propagation) | resource |
| [aws_ec2_transit_gateway_vpc_attachment.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/ec2_transit_gateway_vpc_attachment) | resource |

## Inputs

| Name | Description | Type | Default | Required |
|------|-------------|------|---------|:--------:|
| <a name="input_amazon_side_asn"></a> [amazon\_side\_asn](#input\_amazon\_side\_asn) | Amazon-side BGP ASN for this Transit Gateway (must be unique per region in the design). | `number` | n/a | yes |
| <a name="input_name_prefix"></a> [name\_prefix](#input\_name\_prefix) | Org/env/region prefix for resource names, e.g. "gradyent-prod-euw1". | `string` | n/a | yes |
| <a name="input_route_table_names"></a> [route\_table\_names](#input\_route\_table\_names) | Names of the TGW route tables to create for segmentation. Typical set:<br/>  ["hub", "spokes", "onprem"]<br/>- "spokes" : workload/shared attachments associate here; default route -> inspection.<br/>- "onprem" : DX/VPN attachments associate here; can reach spokes directly.<br/>- "hub"    : inspection VPC attachment; sees everything. | `list(string)` | n/a | yes |
| <a name="input_appliance_mode_attachments"></a> [appliance\_mode\_attachments](#input\_appliance\_mode\_attachments) | Attachment names that require appliance mode (stateful firewall flow symmetry). Usually the inspection VPC. | `set(string)` | `[]` | no |
| <a name="input_tags"></a> [tags](#input\_tags) | Tags merged onto every resource. | `map(string)` | `{}` | no |
| <a name="input_vpc_attachments"></a> [vpc\_attachments](#input\_vpc\_attachments) | Map of attachment name => attachment config.<br/>  vpc\_id       : VPC to attach.<br/>  subnet\_ids   : one TGW subnet per AZ.<br/>  associate\_to : route-table name this attachment is ASSOCIATED with (whose routes it uses).<br/>  propagate\_to : route-table names this attachment's routes are PROPAGATED into.<br/>Association controls what an attachment can reach; propagation controls who can reach it. | <pre>map(object({<br/>    vpc_id       = string<br/>    subnet_ids   = list(string)<br/>    associate_to = string<br/>    propagate_to = list(string)<br/>  }))</pre> | `{}` | no |

## Outputs

| Name | Description |
|------|-------------|
| <a name="output_amazon_side_asn"></a> [amazon\_side\_asn](#output\_amazon\_side\_asn) | Amazon-side ASN of this TGW. |
| <a name="output_route_table_ids"></a> [route\_table\_ids](#output\_route\_table\_ids) | Map of route-table name => TGW route-table ID (for static routes to NFW, etc.). |
| <a name="output_transit_gateway_arn"></a> [transit\_gateway\_arn](#output\_transit\_gateway\_arn) | ARN of the Transit Gateway (needed for DX Gateway / peering associations). |
| <a name="output_transit_gateway_id"></a> [transit\_gateway\_id](#output\_transit\_gateway\_id) | ID of the Transit Gateway. |
| <a name="output_vpc_attachment_ids"></a> [vpc\_attachment\_ids](#output\_vpc\_attachment\_ids) | Map of attachment name => attachment ID. |
<!-- END_TF_DOCS -->
