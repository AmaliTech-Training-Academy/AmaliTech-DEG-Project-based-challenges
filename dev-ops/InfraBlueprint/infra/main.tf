terraform {
  required_version = ">= 1.5"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }

  # Uncomment and configure once your S3 backend bucket exists.
  backend "s3" {
    bucket = "vela-payments-tfstate-ebel-frank"
    key    = "vela-payments/terraform.tfstate"
    region = "us-east-1"
  }
}

provider "aws" {
  region = var.aws_region

  # Tag all resources with Project="vela-payments"
  default_tags {
    tags = {
      Project = "vela-payments"
    }
  }
}
