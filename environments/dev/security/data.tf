data "terraform_remote_state" "network" {
  backend = "s3"

  config = {
    bucket = var.state_bucket_name
    key    = "${var.environment}/network/terraform.tfstate"
    region = var.aws_region
  }
}