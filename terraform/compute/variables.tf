variable "workspace_host" {
  description = "Azure Databricks workspace URL"
  type        = string
}

variable "databricks_config_profile" {
  description = "Databricks CLI authentication profile"
  type        = string
}

variable "cluster_name" {
  description = "Databricks cluster name"
  type        = string
}

variable "spark_version" {
  description = "Databricks Runtime version"
  type        = string
}

variable "node_type_id" {
  description = "Worker node instance type"
  type        = string
}

variable "driver_node_type_id" {
  description = "Driver node instance type"
  type        = string
}

variable "is_single_node" {
  description = "Whether the cluster is configured as single-node"
  type        = bool
}

variable "num_workers" {
  description = "Number of worker nodes"
  type        = number
}

variable "autotermination_minutes" {
  description = "Cluster auto-termination timeout in minutes"
  type        = number
}

variable "kind" {
  description = "Databricks cluster kind"
  type        = string
}

variable "data_security_mode" {
  description = "Cluster data security mode"
  type        = string
}

variable "single_user_name" {
  description = "User assigned to a single-user cluster"
  type        = string
}


variable "runtime_engine" {
  description = "Databricks runtime engine"
  type        = string
}

variable "use_ml_runtime" {
  description = "Whether to use Databricks ML Runtime"
  type        = bool
}

variable "enable_elastic_disk" {
  description = "Whether elastic disk is enabled"
  type        = bool
}

variable "enable_local_disk_encryption" {
  description = "Whether local disk encryption is enabled"
  type        = bool
}

variable "custom_tags" {
  description = "Custom cluster tags"
  type        = map(string)
}

variable "spark_conf" {
  description = "Spark configuration properties"
  type        = map(string)
}

variable "azure_availability" {
  description = "Azure availability setting"
  type        = string
}

variable "azure_first_on_demand" {
  description = "Number of first on-demand nodes"
  type        = number
}

variable "azure_spot_bid_max_price" {
  description = "Maximum Azure spot bid price"
  type        = number
}

variable "policy_name" {
  description = "Databricks cluster policy name"
  type        = string
}

variable "policy_description" {
  description = "Databricks cluster policy description"
  type        = string
}

variable "policy_family_id" {
  description = "Databricks cluster policy family ID"
  type        = string
}
