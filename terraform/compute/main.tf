# Preserve the existing Cluster state address during module migration
moved {
  from = databricks_cluster.genai_engineering_dev_classic
  to   = module.databricks_cluster.databricks_cluster.genai_engineering_dev_classic
}

# Databricks Cluster Module
module "databricks_cluster" {
  source = "../../modules/databricks-cluster"

  cluster_name                 = var.cluster_name
  spark_version                = var.spark_version
  node_type_id                 = var.node_type_id
  driver_node_type_id          = var.driver_node_type_id
  is_single_node               = var.is_single_node
  num_workers                  = var.num_workers
  autotermination_minutes      = var.autotermination_minutes
  kind                         = var.kind
  data_security_mode           = var.data_security_mode
  single_user_name             = var.single_user_name
  policy_id                    = var.policy_id
  runtime_engine               = var.runtime_engine
  use_ml_runtime               = var.use_ml_runtime
  enable_elastic_disk          = var.enable_elastic_disk
  enable_local_disk_encryption = var.enable_local_disk_encryption
  custom_tags                  = var.custom_tags
  spark_conf                   = var.spark_conf
  azure_availability           = var.azure_availability
  azure_first_on_demand        = var.azure_first_on_demand
  azure_spot_bid_max_price     = var.azure_spot_bid_max_price
}
