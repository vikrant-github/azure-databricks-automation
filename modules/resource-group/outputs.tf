output "id" {
  description = "Azure Resource Group ID"
  value       = azurerm_resource_group.databricks.id
}

output "name" {
  description = "Azure Resource Group name"
  value       = azurerm_resource_group.databricks.name
}

output "location" {
  description = "Azure Resource Group location"
  value       = azurerm_resource_group.databricks.location
}
