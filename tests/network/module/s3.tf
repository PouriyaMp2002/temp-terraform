resource "aws_s3_bucket" "test" {
  bucket_prefix = "${local.name}-"
  force_destroy = false
}

resource "aws_s3_bucket_public_access_block" "test" {
  bucket                  = aws_s3_bucket.test.id
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

resource "aws_s3_object" "test" {
  bucket       = aws_s3_bucket.test.id
  key          = "test.txt"
  content      = local.test_text
  content_type = "text/plain"
}

# Deny only the probe role, not the Terraform operator. This keeps refresh
# and cleanup possible from outside the VPC. No shared endpoint is modified.
resource "aws_s3_bucket_policy" "test" {
  bucket = aws_s3_bucket.test.id
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Sid       = "RequireGatewayEndpointForProbe"
      Effect    = "Deny"
      Principal = { AWS = aws_iam_role.probe.arn }
      Action    = "s3:GetObject"
      Resource  = "${aws_s3_bucket.test.arn}/test.txt"
      Condition = {
        StringNotEquals = {
          "aws:SourceVpce" = var.fault_mode == "s3-policy" ? "vpce-00000000000000000" : local.network.s3_endpoint_id
        }
      }
    }]
  })
  depends_on = [aws_s3_bucket_public_access_block.test, aws_iam_role_policy.s3]
}
