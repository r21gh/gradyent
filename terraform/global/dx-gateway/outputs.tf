output "dx_gateway_id" {
  description = "ID of the Direct Connect Gateway."
  value       = module.dx.dx_gateway_id
}

output "transit_vif_id" {
  description = "ID of the transit virtual interface."
  value       = module.dx.transit_vif_id
}
