data "aws_iam_policy_document" "redshift_assume_role" {
  statement {
    effect = "Allow"

    principals {
      type = "Service"

      identifiers = [
        "redshift.amazonaws.com",
        "redshift-serverless.amazonaws.com"
      ]
    }

    actions = [
      "sts:AssumeRole"
    ]
  }
}

resource "aws_iam_role" "redshift_s3_copy" {
  name = "platform-02-redshift-s3-copy"

  assume_role_policy = data.aws_iam_policy_document.redshift_assume_role.json
}

data "aws_iam_policy_document" "redshift_stage_access" {
  statement {
    effect = "Allow"

    actions = [
      "s3:GetObject",
      "s3:GetObjectVersion"
    ]

    resources = [
      "${aws_s3_bucket.redshift_stage.arn}/*"
    ]
  }

  statement {
    effect = "Allow"

    actions = [
      "s3:ListBucket",
      "s3:GetBucketLocation"
    ]

    resources = [
      aws_s3_bucket.redshift_stage.arn
    ]
  }
}

resource "aws_iam_role_policy" "redshift_stage_access" {
  name = "redshift-stage-read"

  role   = aws_iam_role.redshift_s3_copy.id
  policy = data.aws_iam_policy_document.redshift_stage_access.json
}

resource "aws_iam_user" "airflow_runtime" {
  name = "platform-02-airflow-runtime"
}

data "aws_iam_policy_document" "airflow_runtime" {

  # Existing Project 1 raw-data bucket.
  # Airflow can read/write raw files but cannot delete them.
  statement {
    sid    = "RawBucketObjects"
    effect = "Allow"

    actions = [
      "s3:GetObject",
      "s3:PutObject"
    ]

    resources = [
      "arn:aws:s3:::platform-01-ontario-energy-raw-611932493728/*"
    ]
  }

  # Temporary Project 2 Redshift staging objects.
  statement {
    sid    = "RedshiftStageObjects"
    effect = "Allow"

    actions = [
      "s3:GetObject",
      "s3:PutObject",
      "s3:DeleteObject"
    ]

    resources = [
      "${aws_s3_bucket.redshift_stage.arn}/postgres-snapshot/*"
    ]
  }

  statement {
    sid    = "BucketMetadata"
    effect = "Allow"

    actions = [
      "s3:ListBucket",
      "s3:GetBucketLocation"
    ]

    resources = [
      "arn:aws:s3:::platform-01-ontario-energy-raw-611932493728",
      aws_s3_bucket.redshift_stage.arn
    ]
  }

  # Submit SQL only to this Redshift Serverless workgroup.
  statement {
    sid    = "RedshiftDataExecution"
    effect = "Allow"

    actions = [
      "redshift-data:ExecuteStatement",
      "redshift-data:BatchExecuteStatement"
    ]

    resources = [
      aws_redshiftserverless_workgroup.analytics.arn
    ]
  }

  # Poll and retrieve Data API statements.
  # These API operations do not support workgroup-level resource scoping,
  # so IAM requires Resource = "*".
  statement {
    sid    = "RedshiftStatementResults"
    effect = "Allow"

    actions = [
      "redshift-data:DescribeStatement",
      "redshift-data:GetStatementResult",
      "redshift-data:CancelStatement"
    ]

    resources = ["*"]
  }

  # Required for IAM-authenticated Redshift Serverless connections.
  statement {
    sid    = "RedshiftTemporaryCredentials"
    effect = "Allow"

    actions = [
      "redshift-serverless:GetCredentials"
    ]

    resources = [
      aws_redshiftserverless_workgroup.analytics.arn
    ]
  }
}

resource "aws_iam_user_policy" "airflow_runtime" {
  name = "platform-02-airflow-runtime"
  user = aws_iam_user.airflow_runtime.name

  policy = data.aws_iam_policy_document.airflow_runtime.json
}
