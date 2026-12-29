output "id" {
  description = "Azure Databricks workspace resource ID"
  value       = azapi_resource.databricks_workspace.id
}

output "name" {
  description = "Azure Databricks workspace name"
  value       = azapi_resource.databricks_workspace.name
}

output "location" {
  description = "Azure Databricks workspace location"
  value       = azapi_resource.databricks_workspace.location
}
