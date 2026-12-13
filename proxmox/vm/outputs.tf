output "vm_ids" {
  description = "Proxmox VM IDs by guest hostname."
  value       = { for name, vm in proxmox_virtual_environment_vm.this : name => vm.vm_id }
}
