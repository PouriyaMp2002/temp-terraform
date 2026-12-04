terraform {
  required_version = ">= 1.10.0"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
  }
}

variable "environment" {
  type = string
  validation {
    condition     = contains(["dev", "prod"], var.environment)
    error_message = "Use dev or prod."
  }
}

variable "state_bucket" {
  type = string
}

variable "fault_mode" {
  type    = string
  default = "healthy"
  validation {
    condition     = contains(["healthy", "route", "sg", "nacl", "s3-policy"], var.fault_mode)
    error_message = "Invalid fault mode."
  }
}

data "terraform_remote_state" "network" {
  backend = "s3"
  config = {
    bucket = var.state_bucket
    key    = "${var.environment}/network/terraform.tfstate"
    region = "us-east-1"
  }
}

data "aws_ssm_parameter" "al2023" {
  name = "/aws/service/ami-amazon-linux-latest/al2023-ami-kernel-default-x86_64"
}

locals {
  network    = data.terraform_remote_state.network.outputs
  is_dev     = var.environment == "dev"
  name       = "platform-${var.environment}-nettest"
  test_cidr  = "10.10.48.0/24"
  test_text  = "project02-network-endpoint-proof"
  nat_for_az = { for az in ["a", "b"] : az => (local.is_dev ? "a" : az) }
}

resource "terraform_data" "guard" {
  input = local.network.vpc_id
  lifecycle {
    precondition {
      condition     = local.network.vpc_cidr == (local.is_dev ? "10.10.0.0/16" : "10.20.0.0/16")
      error_message = "The selected network state does not match the environment."
    }
    precondition {
      condition     = toset(keys(local.network.nat_gateway_ids)) == (local.is_dev ? toset(["a"]) : toset(["a", "b"]))
      error_message = "Apply the expected NAT configuration in the network root first."
    }
    precondition {
      condition     = try(startswith(local.network.s3_endpoint_id, "vpce-"), false)
      error_message = "An S3 gateway endpoint must be enabled."
    }
    precondition {
      condition     = length(local.network.isolated_route_table_ids) >= 2
      error_message = "Apply the new isolated route tables and outputs first."
    }
    precondition {
      condition     = local.is_dev || var.fault_mode == "healthy"
      error_message = "Fault injection is development-only."
    }
  }
}
