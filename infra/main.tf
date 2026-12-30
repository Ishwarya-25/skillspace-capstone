data "azurerm_resource_group" "existing" {
  name = var.resource_group_name
}

locals {
  name_prefix = "${var.project_name}-${var.team_name}-${var.environment}"

  common_tags = {
    Project     = var.project_name
    Team        = var.team_name
    Environment = var.environment
    ManagedBy   = "Terraform"
  }
}

# Existing Virtual Network
data "azurerm_virtual_network" "vnet" {
  name                = "${local.name_prefix}-vnet"
  resource_group_name = data.azurerm_resource_group.existing.name
}

# Existing Subnet
data "azurerm_subnet" "subnet" {
  name                 = "${local.name_prefix}-subnet"
  virtual_network_name = data.azurerm_virtual_network.vnet.name
  resource_group_name  = data.azurerm_resource_group.existing.name
}

# Existing Network Security Group
data "azurerm_network_security_group" "nsg" {
  name                = "${local.name_prefix}-nsg"
  resource_group_name = data.azurerm_resource_group.existing.name
}

# Existing Public IP
data "azurerm_public_ip" "public_ip" {
  name                = "${local.name_prefix}-pip"
  resource_group_name = data.azurerm_resource_group.existing.name
}

# Existing Network Interface
data "azurerm_network_interface" "nic" {
  name                = "${local.name_prefix}-nic"
  resource_group_name = data.azurerm_resource_group.existing.name
}

# Existing Ubuntu Linux Virtual Machine
data "azurerm_virtual_machine" "vm" {
  name                = "${local.name_prefix}-vm"
  resource_group_name = data.azurerm_resource_group.existing.name
}
