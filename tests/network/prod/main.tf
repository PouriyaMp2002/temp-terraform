terraform {
  required_version = ">= 1.10.0"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
  }
  backend "s3" {
    bucket       = "platform-tfstate-390402543916-us-east-1"
    key          = "prod/network-tests/terraform.tfstate"
    region       = "us-east-1"
    encrypt      = true
    use_lockfile = true
  }
}

provider "aws" {
  region              = "us-east-1"
  allowed_account_ids = ["390402543916"]
  default_tags {
    tags = {
      Project     = "platform"
      Environment = "prod"
      ManagedBy   = "Terraform"
      Purpose     = "network-test"
    }
  }
}

module "lab" {
  source       = "../module"
  environment  = "prod"
  state_bucket = "platform-tfstate-390402543916-us-east-1"
  fault_mode   = "healthy"
}

output "lab" {
  description = "Network test inventory and expected results"
  value       = module.lab.result
}
