# Set the bucket name from a Terraform variable
resource "aws_s3_bucket" "assets" {
  bucket = var.s3_bucket_name
}

# Block public ACLs and public bucket policies.
resource "aws_s3_bucket_public_access_block" "assets" {
  bucket = aws_s3_bucket.assets.id

  block_public_acls       = true
  ignore_public_acls      = true
  block_public_policy     = true
  restrict_public_buckets = true
}

# Versioning enabled on the bucket.
resource "aws_s3_bucket_versioning" "assets" {
  bucket = aws_s3_bucket.assets.id

  versioning_configuration {
    status = "Enabled"
  }
}

# Block object access for principals other than the EC2 role
data "aws_iam_policy_document" "assets" {
  statement {
    sid       = "DenyObjectAccessOutsideWebRole"
    effect    = "Deny"
    actions   = ["s3:*"]
    resources = ["${aws_s3_bucket.assets.arn}/*"]

    principals {
      type        = "*"
      identifiers = ["*"]
    }

    condition {
      test     = "ArnNotEquals"
      variable = "aws:PrincipalArn"
      values   = [aws_iam_role.web.arn]
    }
  }
}

# Attach the restriction
resource "aws_s3_bucket_policy" "assets" {
  bucket = aws_s3_bucket.assets.id
  policy = data.aws_iam_policy_document.assets.json
}