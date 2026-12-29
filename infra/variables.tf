variable "resource_group_name" {
  description = "Existing trainer-provided Azure resource group"
  type        = string
  default     = "RG-Birlasoft10"
}

variable "location" {
  description = "Azure deployment region"
  type        = string
  default     = "centralindia"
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
  default     = "birlasoft10"
}

variable "vm_size" {
  description = "Trainer-approved Azure VM size"
  type        = string
  default     = "Standard_B2ms"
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

variable "allowed_ssh_cidr" {
  description = "Trainer-approved source IP/CIDR for SSH"
  type        = string

  validation {
    condition     = can(cidrnetmask(var.allowed_ssh_cidr)) && var.allowed_ssh_cidr != "0.0.0.0/0"
    error_message = "Provide an approved IPv4 CIDR. Public SSH access from everywhere is prohibited."
  }
}

variable "managed_identity_id" {
  description = "Resource ID of trainer-provided user-assigned managed identity"
  type        = string
}