# Module: vpn

Redundant Site-to-Site VPN that backs up Direct Connect. Two customer gateways, two BGP connections, four tunnels, strong IKEv2/AES-GCM crypto, PSKs from Secrets Manager.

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
| [aws_customer_gateway.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/customer_gateway) | resource |
| [aws_ec2_transit_gateway_route_table_association.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/ec2_transit_gateway_route_table_association) | resource |
| [aws_ec2_transit_gateway_route_table_propagation.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/ec2_transit_gateway_route_table_propagation) | resource |
| [aws_vpn_connection.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/vpn_connection) | resource |
| [aws_ec2_transit_gateway_vpn_attachment.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/data-sources/ec2_transit_gateway_vpn_attachment) | data source |
| [aws_secretsmanager_secret_version.psk](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/data-sources/secretsmanager_secret_version) | data source |

## Inputs

| Name | Description | Type | Default | Required |
|------|-------------|------|---------|:--------:|
| <a name="input_associate_route_table_id"></a> [associate\_route\_table\_id](#input\_associate\_route\_table\_id) | TGW route-table ID the VPN attachments ASSOCIATE with (the "onprem" table). | `string` | n/a | yes |
| <a name="input_customer_gateways"></a> [customer\_gateways](#input\_customer\_gateways) | On-prem VPN endpoints. Provide TWO for device-level redundancy (one VPN connection is<br/>created per entry, each with two tunnels => 4 tunnels total, active/active via TGW ECMP).<br/>  ip\_address          : public IP of the on-prem router.<br/>  bgp\_asn             : on-prem BGP ASN (e.g. 65000).<br/>  tunnel1\_inside\_cidr : /30 from the 169.254.0.0/16 APIPA range, unique across ALL tunnels.<br/>  tunnel2\_inside\_cidr : second unique /30.<br/>  tunnel1\_psk\_secret\_arn / tunnel2\_psk\_secret\_arn :<br/>                        Secrets Manager ARNs holding the IPsec pre-shared keys.<br/>                        If null, AWS generates a PSK (retrievable from the connection) -<br/>                        acceptable for non-prod, but supply secrets for production. | <pre>map(object({<br/>    ip_address             = string<br/>    bgp_asn                = number<br/>    tunnel1_inside_cidr    = string<br/>    tunnel2_inside_cidr    = string<br/>    tunnel1_psk_secret_arn = optional(string)<br/>    tunnel2_psk_secret_arn = optional(string)<br/>  }))</pre> | n/a | yes |
| <a name="input_name_prefix"></a> [name\_prefix](#input\_name\_prefix) | Org/env/region prefix for resource names, e.g. "gradyent-prod-euw1". | `string` | n/a | yes |
| <a name="input_transit_gateway_id"></a> [transit\_gateway\_id](#input\_transit\_gateway\_id) | Transit Gateway the VPN connections attach to. | `string` | n/a | yes |
| <a name="input_ike_versions"></a> [ike\_versions](#input\_ike\_versions) | Permitted IKE versions. IKEv2 only by default. | `list(string)` | <pre>[<br/>  "ikev2"<br/>]</pre> | no |
| <a name="input_phase1_dh_group_numbers"></a> [phase1\_dh\_group\_numbers](#input\_phase1\_dh\_group\_numbers) | IKE phase-1 DH groups. ECP groups (19-21) only - no legacy MODP <14. | `list(number)` | <pre>[<br/>  19,<br/>  20,<br/>  21<br/>]</pre> | no |
| <a name="input_phase1_encryption_algorithms"></a> [phase1\_encryption\_algorithms](#input\_phase1\_encryption\_algorithms) | IKE phase-1 encryption. AEAD (AES-GCM) only. | `list(string)` | <pre>[<br/>  "AES256-GCM-16"<br/>]</pre> | no |
| <a name="input_phase1_integrity_algorithms"></a> [phase1\_integrity\_algorithms](#input\_phase1\_integrity\_algorithms) | IKE phase-1 integrity. SHA-2 family only. | `list(string)` | <pre>[<br/>  "SHA2-256",<br/>  "SHA2-384",<br/>  "SHA2-512"<br/>]</pre> | no |
| <a name="input_phase2_dh_group_numbers"></a> [phase2\_dh\_group\_numbers](#input\_phase2\_dh\_group\_numbers) | IKE phase-2 DH groups (PFS). ECP groups (19-21) only. | `list(number)` | <pre>[<br/>  19,<br/>  20,<br/>  21<br/>]</pre> | no |
| <a name="input_phase2_encryption_algorithms"></a> [phase2\_encryption\_algorithms](#input\_phase2\_encryption\_algorithms) | IKE phase-2 encryption. AEAD (AES-GCM) only. | `list(string)` | <pre>[<br/>  "AES256-GCM-16"<br/>]</pre> | no |
| <a name="input_phase2_integrity_algorithms"></a> [phase2\_integrity\_algorithms](#input\_phase2\_integrity\_algorithms) | IKE phase-2 integrity. SHA-2 family only. | `list(string)` | <pre>[<br/>  "SHA2-256",<br/>  "SHA2-384",<br/>  "SHA2-512"<br/>]</pre> | no |
| <a name="input_propagate_route_table_ids"></a> [propagate\_route\_table\_ids](#input\_propagate\_route\_table\_ids) | TGW route-table IDs the VPN-learned on-prem routes PROPAGATE into (e.g. spokes, hub). | `list(string)` | `[]` | no |
| <a name="input_tags"></a> [tags](#input\_tags) | Tags merged onto every resource. | `map(string)` | `{}` | no |
| <a name="input_tunnel_startup_action"></a> [tunnel\_startup\_action](#input\_tunnel\_startup\_action) | Who initiates the tunnel. "start" => AWS initiates so tunnels stay up (failover is then pure routing). | `string` | `"start"` | no |

## Outputs

| Name | Description |
|------|-------------|
| <a name="output_customer_gateway_ids"></a> [customer\_gateway\_ids](#output\_customer\_gateway\_ids) | Map of device name => customer gateway ID. |
| <a name="output_tunnel_count"></a> [tunnel\_count](#output\_tunnel\_count) | Total IPsec tunnels (2 per connection). |
| <a name="output_tunnel_outside_addresses"></a> [tunnel\_outside\_addresses](#output\_tunnel\_outside\_addresses) | Map of device name => the two AWS-side tunnel public IPs (for on-prem config). |
| <a name="output_vpn_attachment_ids"></a> [vpn\_attachment\_ids](#output\_vpn\_attachment\_ids) | Map of device name => TGW VPN attachment ID (used by alarms/monitoring). |
| <a name="output_vpn_connection_ids"></a> [vpn\_connection\_ids](#output\_vpn\_connection\_ids) | Map of device name => VPN connection ID. |
<!-- END_TF_DOCS -->
