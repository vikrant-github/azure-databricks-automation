terraform {
  required_version = ">= 1.5.0"

  required_providers {
    databricks = {
      source  = "databricks/databricks"
      version = "= 1.149.0"
    }
  }
}

provider "databricks" {
  host    = var.workspace_host
  profile = var.databricks_config_profile
}
