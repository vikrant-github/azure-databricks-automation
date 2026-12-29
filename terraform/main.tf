# Preserve the existing Resource Group state address
moved {
  from = azurerm_resource_group.databricks
  to   = module.resource_group.azurerm_resource_group.databricks
}

# Migrate the existing Workspace into the reusable module
moved {
  from = azapi_resource.databricks_workspace
  to   = module.databricks_workspace.azapi_resource.databricks_workspace
}

# Resource Group Module
module "resource_group" {
  source = "../modules/resource-group"

  resource_group_name = var.resource_group_name
  location            = var.location
  tags                = var.tags
}

# Databricks Workspace Module
module "databricks_workspace" {
  source = "../modules/databricks-workspace"

  workspace_name            = var.workspace_name
  resource_group_id         = module.resource_group.id
  managed_resource_group_id = "/subscriptions/${var.subscription_id}/resourceGroups/${var.managed_resource_group_name}"
  location                  = var.location
  workspace_sku             = var.workspace_sku
  tags                      = var.tags

  compute_mode                      = var.compute_mode
  catalog_initial_name              = var.catalog_initial_name
  catalog_initial_type              = var.catalog_initial_type
  enable_no_public_ip               = var.enable_no_public_ip
  nat_gateway_name                  = var.nat_gateway_name
  prepare_encryption                = var.prepare_encryption
  public_ip_name                    = var.public_ip_name
  require_infrastructure_encryption = var.require_infrastructure_encryption
  storage_account_name              = var.storage_account_name
  storage_account_sku_name          = var.storage_account_sku_name
  vnet_address_prefix               = var.vnet_address_prefix
}
