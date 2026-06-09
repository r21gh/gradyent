# Module: dx

Direct Connect Gateway plus the transit VIF, associated to both regional Transit Gateways so on-prem reaches either region over one circuit.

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
| [aws_dx_gateway.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/dx_gateway) | resource |
| [aws_dx_gateway_association.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/dx_gateway_association) | resource |
| [aws_dx_transit_virtual_interface.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/dx_transit_virtual_interface) | resource |

## Inputs

| Name | Description | Type | Default | Required |
|------|-------------|------|---------|:--------:|
| <a name="input_dx_connection_id"></a> [dx\_connection\_id](#input\_dx\_connection\_id) | ID of the PHYSICAL Direct Connect connection (dxcon-...). Ordered out-of-band from AWS /<br/>the colo provider (LOA-CFA cross-connect) and imported/referenced here.<br/>MACsec (layer-2 encryption) is enabled on this connection where the port supports it. | `string` | n/a | yes |
| <a name="input_dx_gateway_asn"></a> [dx\_gateway\_asn](#input\_dx\_gateway\_asn) | Amazon-side BGP ASN for the Direct Connect Gateway (global). Distinct from each TGW ASN. | `number` | n/a | yes |
| <a name="input_name_prefix"></a> [name\_prefix](#input\_name\_prefix) | Org/env prefix for resource names, e.g. "gradyent-prod". | `string` | n/a | yes |
| <a name="input_tgw_associations"></a> [tgw\_associations](#input\_tgw\_associations) | Map of region label => association to a Transit Gateway.<br/>  transit\_gateway\_id : the TGW to associate with this DX Gateway.<br/>  allowed\_prefixes   : AWS-side CIDRs advertised TO on-prem over DX for that region<br/>                       (e.g. ["10.10.0.0/14"] for the primary region's VPCs). | <pre>map(object({<br/>    transit_gateway_id = string<br/>    allowed_prefixes   = list(string)<br/>  }))</pre> | n/a | yes |
| <a name="input_transit_vif_bgp_asn"></a> [transit\_vif\_bgp\_asn](#input\_transit\_vif\_bgp\_asn) | On-prem BGP ASN peering over the transit VIF (e.g. 65000). | `number` | n/a | yes |
| <a name="input_tags"></a> [tags](#input\_tags) | Tags merged onto every resource. | `map(string)` | `{}` | no |
| <a name="input_transit_vif_bgp_auth_key"></a> [transit\_vif\_bgp\_auth\_key](#input\_transit\_vif\_bgp\_auth\_key) | Optional BGP MD5 auth key for the transit VIF. Strongly recommended; source from Secrets Manager. | `string` | `null` | no |
| <a name="input_transit_vif_vlan"></a> [transit\_vif\_vlan](#input\_transit\_vif\_vlan) | 802.1Q VLAN for the transit virtual interface. | `number` | `4094` | no |

## Outputs

| Name | Description |
|------|-------------|
| <a name="output_dx_gateway_association_ids"></a> [dx\_gateway\_association\_ids](#output\_dx\_gateway\_association\_ids) | Map of region label => DX Gateway association ID. |
| <a name="output_dx_gateway_id"></a> [dx\_gateway\_id](#output\_dx\_gateway\_id) | ID of the Direct Connect Gateway. |
| <a name="output_transit_vif_id"></a> [transit\_vif\_id](#output\_transit\_vif\_id) | ID of the transit virtual interface. |
<!-- END_TF_DOCS -->
