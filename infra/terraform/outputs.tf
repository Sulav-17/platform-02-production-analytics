output "namespace_name" {
  value = aws_redshiftserverless_namespace.analytics.namespace_name
}

output "workgroup_name" {
  value = aws_redshiftserverless_workgroup.analytics.workgroup_name
}

output "database_name" {
  value = var.database_name
}

output "admin_secret_arn" {
  value     = aws_redshiftserverless_namespace.analytics.admin_password_secret_arn
  sensitive = true
}

output "redshift_stage_bucket" {
  value = aws_s3_bucket.redshift_stage.bucket
}

output "redshift_copy_role_arn" {
  value = aws_iam_role.redshift_s3_copy.arn
}

output "airflow_runtime_user_name" {
  value = aws_iam_user.airflow_runtime.name
}

output "airflow_runtime_user_arn" {
  value = aws_iam_user.airflow_runtime.arn
}
