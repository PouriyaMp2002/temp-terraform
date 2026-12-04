resource "aws_s3_bucket_cors_configuration" "this" {
  count = length(var.allowed_origins) > 0 ? 1 : 0

  bucket = aws_s3_bucket.this.id

  cors_rule {
    allowed_headers = ["*"]

    allowed_methods = [
      "GET",
      "PUT",
      "HEAD"
    ]

    allowed_origins = var.allowed_origins

    expose_headers = [
      "ETag",
      "x-amz-version-id"
    ]

    max_age_seconds = 3600
  }
}