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
