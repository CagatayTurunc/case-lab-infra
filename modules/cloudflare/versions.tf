terraform {
  required_version = ">= 1.10"
  required_providers {
    # root.hcl her bileşene AWS provider'ı üretiyor, state de S3'te
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
    cloudflare = {
      source  = "cloudflare/cloudflare"
      version = "~> 5.30"
    }
  }
}
