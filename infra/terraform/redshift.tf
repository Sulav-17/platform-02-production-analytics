resource "aws_redshiftserverless_namespace" "analytics" {
  namespace_name        = var.namespace_name
  db_name               = var.database_name
  admin_username        = "platform_admin"
  manage_admin_password = true

  log_exports = [
    "connectionlog",
    "userlog"
  ]

  iam_roles = [
    aws_iam_role.redshift_s3_copy.arn
  ]

  default_iam_role_arn = aws_iam_role.redshift_s3_copy.arn
}

resource "aws_redshiftserverless_workgroup" "analytics" {
  namespace_name = aws_redshiftserverless_namespace.analytics.namespace_name
  workgroup_name = var.workgroup_name

  base_capacity = 4
  max_capacity  = 4
  port          = 5439

  publicly_accessible = true

  security_group_ids = [
    aws_security_group.redshift.id
  ]

  subnet_ids = data.aws_subnets.default.ids

  config_parameter {
    parameter_key   = "auto_mv"
    parameter_value = "true"
  }

  config_parameter {
    parameter_key   = "datestyle"
    parameter_value = "ISO, MDY"
  }

  config_parameter {
    parameter_key   = "enable_case_sensitive_identifier"
    parameter_value = "false"
  }

  config_parameter {
    parameter_key   = "enable_user_activity_logging"
    parameter_value = "true"
  }

  config_parameter {
    parameter_key   = "max_query_execution_time"
    parameter_value = "14400"
  }

  config_parameter {
    parameter_key   = "query_group"
    parameter_value = "default"
  }

  config_parameter {
    parameter_key   = "search_path"
    parameter_value = "$user, public"
  }

  config_parameter {
    parameter_key   = "use_fips_ssl"
    parameter_value = "false"
  }

  config_parameter {
    parameter_key   = "require_ssl"
    parameter_value = "true"
  }
}

resource "aws_redshiftserverless_usage_limit" "daily_compute" {
  resource_arn = aws_redshiftserverless_workgroup.analytics.arn

  usage_type    = "serverless-compute"
  amount        = 4
  period        = "daily"
  breach_action = "deactivate"
}