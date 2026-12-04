terraform {
  backend "s3" {
    bucket = "platform-tfstate-390402543916-us-east-1"
    key    = "dev/observability/terraform.tfstate"
    region = "us-east-1"

    encrypt      = true
    use_lockfile = true
  }
}