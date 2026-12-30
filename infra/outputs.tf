output "resource_group_name" {
  description = "Azure resource group"
  value       = data.azurerm_resource_group.existing.name
}

output "vm_name" {
  description = "SkillSpace Linux VM name"
  value       = azurerm_linux_virtual_machine.vm.name
}

output "vm_public_ip" {
  description = "Public IP address of SkillSpace VM"
  value       = azurerm_public_ip.public_ip.ip_address
}

output "vm_private_ip" {
  description = "Private IP address of SkillSpace VM"
  value       = azurerm_network_interface.nic.private_ip_address
}

output "vnet_name" {
  description = "Virtual network name"
  value       = azurerm_virtual_network.vnet.name
}

output "ssh_username" {
  description = "VM administrator username"
  value       = var.admin_username
}

output "storage_account_name" {
  description = "Azure Storage Account name for artifacts and tfstate"
  value       = azurerm_storage_account.skillspace_sa.name
}

output "artifacts_container_name" {
  description = "Blob container for release ZIP artifacts"
  value       = azurerm_storage_container.artifacts.name
}

output "tfstate_container_name" {
  description = "Blob container for Terraform remote state"
  value       = azurerm_storage_container.tfstate.name
}
