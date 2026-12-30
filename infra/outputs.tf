output "resource_group_name" {
  description = "Azure resource group"
  value       = data.azurerm_resource_group.existing.name
}

output "vm_name" {
  description = "SkillSpace Linux VM name"
  value       = data.azurerm_virtual_machine.vm.name
}

output "vm_public_ip" {
  description = "Public IP address of SkillSpace VM"
  value       = data.azurerm_public_ip.public_ip.ip_address
}

output "vm_private_ip" {
  description = "Private IP address of SkillSpace VM"
  value       = data.azurerm_network_interface.nic.private_ip_address
}

output "vnet_name" {
  description = "Virtual network name"
  value       = data.azurerm_virtual_network.vnet.name
}

output "ssh_username" {
  description = "VM administrator username"
  value       = var.admin_username
}
