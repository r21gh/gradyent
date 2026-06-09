output "dx_gateway_id" {
  description = "ID of the Direct Connect Gateway."
  value       = aws_dx_gateway.this.id
}

output "transit_vif_id" {
  description = "ID of the transit virtual interface."
  value       = aws_dx_transit_virtual_interface.this.id
}

output "dx_gateway_association_ids" {
  description = "Map of region label => DX Gateway association ID."
  value       = { for k, a in aws_dx_gateway_association.this : k => a.id }
}
