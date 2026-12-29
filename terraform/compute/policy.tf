resource "databricks_cluster_policy" "personal_compute" {
  name             = "Personal Compute"
  description      = "Use with small-to-medium data or libraries like pandas and scikit-learn. Spark runs in local mode."
  policy_family_id = "personal-vm"

  lifecycle {
    prevent_destroy = true
  }
}
