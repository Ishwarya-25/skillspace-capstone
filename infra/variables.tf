variable "subscription_id" {
  description = "Trainer-approved Azure subscription ID"
  type        = string
}

variable "resource_group_name" {
  description = "Existing trainer-provided Azure resource group"
  type        = string
}

variable "location" {
  description = "Azure deployment region"
  type        = string
}

variable "vnet_address_space" {
  description = "Address spaces for the SkillSpace virtual network"
  type        = list(string)
  default     = ["10.40.0.0/16"]

  validation {
    condition     = length(var.vnet_address_space) > 0 && alltrue([for cidr in var.vnet_address_space : can(cidrnetmask(cidr))])
    error_message = "Provide one or more valid IPv4 CIDR blocks for the VNet."
  }
}

variable "subnet_address_prefix" {
  description = "Address prefix for the SkillSpace subnet"
  type        = string

  validation {
    condition     = can(cidrnetmask(var.subnet_address_prefix))
    error_message = "Provide a valid IPv4 CIDR block for the subnet."
  }
}

variable "project_name" {
  description = "Project name"
  type        = string
  default     = "skillspace"
}

variable "environment" {
  description = "Deployment environment"
  type        = string
  default     = "dev"
}

variable "team_name" {
  description = "Team identifier"
  type        = string
}

variable "vm_size" {
  description = "Trainer-approved Azure VM size"
  type        = string
}

variable "admin_username" {
  description = "Linux VM administrator username"
  type        = string
  default     = "azureuser"
}

variable "ssh_public_key" {
  description = "Trainer-approved SSH public key"
  type        = string
  sensitive   = true
}

variable "allowed_ssh_cidrs" {
  description = "Trainer-approved source IPv4 CIDRs for SSH"
  type        = list(string)

  validation {
    condition     = length(var.allowed_ssh_cidrs) > 0 && length(var.allowed_ssh_cidrs) <= 50 && alltrue([for cidr in var.allowed_ssh_cidrs : can(cidrnetmask(cidr)) && cidr != "0.0.0.0/0"])
    error_message = "Provide 1 to 50 approved IPv4 CIDRs. Public SSH access from everywhere is prohibited."
  }
}

variable "managed_identity_id" {
  description = "Resource ID of trainer-provided user-assigned managed identity"
  type        = string
}
