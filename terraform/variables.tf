variable "subscription_id" {
  description = "Azure subscription ID"
  type        = string
}

variable "resource_group_name" {
  description = "Azure resource group for Databricks workspace"
  type        = string
}

variable "location" {
  description = "Azure region"
  type        = string
}

variable "workspace_name" {
  description = "Azure Databricks workspace name"
  type        = string
}

variable "managed_resource_group_name" {
  description = "Databricks managed resource group name"
  type        = string
}

variable "workspace_sku" {
  description = "Azure Databricks workspace SKU"
  type        = string
}

variable "tags" {
  description = "Common Azure resource tags"
  type        = map(string)
}

variable "compute_mode" {
  description = "Azure Databricks workspace compute mode"
  type        = string
}

variable "catalog_initial_name" {
  description = "Initial catalog name"
  type        = string
}

variable "catalog_initial_type" {
  description = "Initial catalog type"
  type        = string
}

variable "enable_no_public_ip" {
  description = "Whether to disable public IP addresses for workspace compute"
  type        = bool
}

variable "nat_gateway_name" {
  description = "Name of the NAT gateway"
  type        = string
}

variable "prepare_encryption" {
  description = "Whether to prepare encryption"
  type        = bool
}

variable "public_ip_name" {
  description = "Name of the public IP resource"
  type        = string
}

variable "require_infrastructure_encryption" {
  description = "Whether infrastructure encryption is required"
  type        = bool
}

variable "storage_account_name" {
  description = "Name of the workspace storage account"
  type        = string
}

variable "storage_account_sku_name" {
  description = "SKU of the workspace storage account"
  type        = string
}

variable "vnet_address_prefix" {
  description = "Address prefix for the workspace virtual network"
  type        = string
}
