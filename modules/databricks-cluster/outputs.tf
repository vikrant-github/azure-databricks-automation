output "cluster_id" {
  description = "Databricks cluster ID"
  value       = databricks_cluster.genai_engineering_dev_classic.cluster_id
}

output "cluster_name" {
  description = "Databricks cluster name"
  value       = databricks_cluster.genai_engineering_dev_classic.cluster_name
}

output "cluster_url" {
  description = "Databricks cluster URL"
  value       = databricks_cluster.genai_engineering_dev_classic.url
}
