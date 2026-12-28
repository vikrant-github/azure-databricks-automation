# Import the existing Azure Resource Group
import {
  to = azurerm_resource_group.databricks
  id = "/subscriptions/425b7fa0-4ec2-41d7-aedd-78e104265612/resourceGroups/rg-databricks-genai"
}

# Import the existing Azure Databricks Workspace
import {
  to = azapi_resource.databricks_workspace
  id = "/subscriptions/425b7fa0-4ec2-41d7-aedd-78e104265612/resourceGroups/rg-databricks-genai/providers/Microsoft.Databricks/workspaces/databricks-genai-workspace?api-version=2025-10-01-preview"
}

# Existing Resource Group
resource "azurerm_resource_group" "databricks" {
  name     = var.resource_group_name
  location = var.location
  tags     = var.tags
}

# Existing Databricks Workspace
resource "azapi_resource" "databricks_workspace" {
  type      = "Microsoft.Databricks/workspaces@2025-10-01-preview"
  name      = var.workspace_name
  parent_id = azurerm_resource_group.databricks.id
  location  = var.location

  body = {
    properties = {
      computeMode = "Hybrid"

      defaultCatalog = {
        initialName = ""
        initialType = "UnityCatalog"
      }

      managedResourceGroupId = "/subscriptions/425b7fa0-4ec2-41d7-aedd-78e104265612/resourceGroups/databricks-managed-rg"

      parameters = {
        enableNoPublicIp = {
          type  = "Bool"
          value = true
        }

        natGatewayName = {
          type  = "String"
          value = "nat-gateway"
        }

        prepareEncryption = {
          type  = "Bool"
          value = false
        }

        publicIpName = {
          type  = "String"
          value = "nat-gw-public-ip"
        }

        requireInfrastructureEncryption = {
          type  = "Bool"
          value = false
        }

        storageAccountName = {
          type  = "String"
          value = "dbstorageic556afupjwae"
        }

        storageAccountSkuName = {
          type  = "String"
          value = "Standard_ZRS"
        }

        vnetAddressPrefix = {
          type  = "String"
          value = "10.139"
        }
      }
    }

    sku = {
      name = var.workspace_sku
    }

    tags = var.tags
  }
}