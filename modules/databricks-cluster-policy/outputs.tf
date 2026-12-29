output "policy_id" {
  description = "ID of the Databricks cluster policy"
  value       = databricks_cluster_policy.personal_compute.id
}

output "policy_name" {
  description = "Name of the Databricks cluster policy"
  value       = databricks_cluster_policy.personal_compute.name
}
