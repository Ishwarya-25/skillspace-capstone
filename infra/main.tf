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

# Virtual Network
resource "azurerm_virtual_network" "vnet" {
  name                = "${local.name_prefix}-vnet"
  address_space       = var.vnet_address_space
  location            = var.location
  resource_group_name = data.azurerm_resource_group.existing.name

  tags = local.common_tags
}

# Subnet
resource "azurerm_subnet" "subnet" {
  name                 = "${local.name_prefix}-subnet"
  resource_group_name  = data.azurerm_resource_group.existing.name
  virtual_network_name = azurerm_virtual_network.vnet.name
  address_prefixes     = [var.subnet_address_prefix]
}

# Network Security Group
resource "azurerm_network_security_group" "nsg" {
  name                = "${local.name_prefix}-nsg"
  location            = var.location
  resource_group_name = data.azurerm_resource_group.existing.name

  dynamic "security_rule" {
    for_each = var.allowed_ssh_cidrs

    content {
      name                       = "AllowApprovedSSH${security_rule.key}"
      priority                   = 100 + security_rule.key
      direction                  = "Inbound"
      access                     = "Allow"
      protocol                   = "Tcp"
      source_port_range          = "*"
      destination_port_range     = "22"
      source_address_prefix      = security_rule.value
      destination_address_prefix = "*"
    }
  }

  tags = local.common_tags
}

# Public IP
resource "azurerm_public_ip" "public_ip" {
  name                = "${local.name_prefix}-pip"
  location            = var.location
  resource_group_name = data.azurerm_resource_group.existing.name

  allocation_method = "Static"
  sku               = "Standard"

  tags = local.common_tags
}

# Network Interface
resource "azurerm_network_interface" "nic" {
  name                = "${local.name_prefix}-nic"
  location            = var.location
  resource_group_name = data.azurerm_resource_group.existing.name

  ip_configuration {
    name                          = "internal"
    subnet_id                     = azurerm_subnet.subnet.id
    private_ip_address_allocation = "Dynamic"
    public_ip_address_id          = azurerm_public_ip.public_ip.id
  }

  tags = local.common_tags
}

# Attach NSG to NIC
resource "azurerm_network_interface_security_group_association" "nsg_association" {
  network_interface_id      = azurerm_network_interface.nic.id
  network_security_group_id = azurerm_network_security_group.nsg.id
}

# Ubuntu Linux Virtual Machine
resource "azurerm_linux_virtual_machine" "vm" {
  name                = "${local.name_prefix}-vm"
  resource_group_name = data.azurerm_resource_group.existing.name
  location            = var.location
  size                = var.vm_size

  admin_username                  = var.admin_username
  disable_password_authentication = true

  network_interface_ids = [
    azurerm_network_interface.nic.id
  ]

  admin_ssh_key {
    username   = var.admin_username
    public_key = var.ssh_public_key
  }

  os_disk {
    caching              = "ReadWrite"
    storage_account_type = "Standard_LRS"
    disk_size_gb         = 64
  }

  source_image_reference {
    publisher = "Canonical"
    offer     = "ubuntu-24_04-lts"
    sku       = "server"
    version   = "latest"
  }

  custom_data = base64encode(templatefile("${path.module}/../scripts/bootstrap-vm.sh.tftpl", {
    prometheus_config_b64  = base64encode(file("${path.module}/../monitoring/prometheus.yml"))
    alert_rules_b64        = base64encode(file("${path.module}/../monitoring/alert_rules.yml"))
    blackbox_config_b64    = base64encode(file("${path.module}/../monitoring/blackbox.yml"))
    datasource_b64         = base64encode(file("${path.module}/../monitoring/grafana-datasource.yml"))
    dashboard_provider_b64 = base64encode(file("${path.module}/../monitoring/grafana-dashboard-provider.yml"))
    dashboard_b64          = base64encode(file("${path.module}/../monitoring/skillspace-dashboard.json"))
    release_script_b64     = base64encode(file("${path.module}/../scripts/vm-release.sh"))
  }))

  identity {
    type = "UserAssigned"

    identity_ids = [
      var.managed_identity_id
    ]
  }

  boot_diagnostics {}

  tags = local.common_tags

  depends_on = [
    azurerm_network_interface_security_group_association.nsg_association
  ]
}