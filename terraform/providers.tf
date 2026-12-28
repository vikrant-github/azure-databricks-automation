terraform {
  required_version = ">= 1.5.0"

  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "= 5.16.0"
    }

    databricks = {
      source  = "databricks/databricks"
      version = "= 1.149.0"
    }

    azapi = {
     source  = "Azure/azapi"
     version = "= 2.9.0"
    }
  }
}

provider "azurerm" {
  features {}
  subscription_id = "425b7fa0-4ec2-41d7-aedd-78e104265612"
}