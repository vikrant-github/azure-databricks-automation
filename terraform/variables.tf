variable "resource_group_name" {
  description = "Azure resource group for Databricks workspace"
  type        = string
  default     = "rg-databricks-genai"
}

variable "location" {
  description = "Azure region"
  type        = string
  default     = "eastus"
}

variable "workspace_name" {
  description = "Azure Databricks workspace name"
  type        = string
  default     = "databricks-genai-workspace"
}

variable "managed_resource_group_name" {
  description = "Databricks managed resource group"
  type        = string
  default     = "databricks-managed-rg"
}

variable "workspace_sku" {
  description = "Azure Databricks workspace SKU"
  type        = string
  default     = "premium"
}

variable "tags" {
  description = "Common Azure resource tags"
  type        = map(string)

  default = {
    Environment = "Development"
    Owner       = "Vikrant"
    Project     = "Azure-Databricks-Engineering"
  }
}