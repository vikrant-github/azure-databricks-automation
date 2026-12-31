resource "azapi_resource" "databricks_workspace" {
  type      = "Microsoft.Databricks/workspaces@2025-10-01-preview"
  name      = var.workspace_name
  parent_id = var.resource_group_id
  location  = var.location

  body = {
    properties = {
      computeMode = var.compute_mode

      defaultCatalog = {
        initialName = var.catalog_initial_name
        initialType = var.catalog_initial_type
      }

      managedResourceGroupId = var.managed_resource_group_id

      parameters = {
        enableNoPublicIp = {
          type  = "Bool"
          value = var.enable_no_public_ip
        }

        natGatewayName = {
          type  = "String"
          value = var.nat_gateway_name
        }

        prepareEncryption = {
          type  = "Bool"
          value = var.prepare_encryption
        }

        publicIpName = {
          type  = "String"
          value = var.public_ip_name
        }

        requireInfrastructureEncryption = {
          type  = "Bool"
          value = var.require_infrastructure_encryption
        }

        storageAccountName = {
          type  = "String"
          value = var.storage_account_name
        }

        storageAccountSkuName = {
          type  = "String"
          value = var.storage_account_sku_name
        }

        vnetAddressPrefix = {
          type  = "String"
          value = var.vnet_address_prefix
        }
      }
    }

    sku = {
      name = var.workspace_sku
    }

    tags = var.tags
  }
  delete_query_parameters = {
    forceDeletion = ["true"]
  }
}
