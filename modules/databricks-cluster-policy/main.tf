resource "databricks_cluster_policy" "personal_compute" {
  name             = var.policy_name
  description      = var.policy_description
  policy_family_id = var.policy_family_id

  lifecycle {
    prevent_destroy = true
  }
}
