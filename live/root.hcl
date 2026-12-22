# Bütün bileşenlerin ortak ayarları. Her bileşen bu dosyayı include eder.

locals {
  # Ortam ve bölge bilgisi alt klasörlerden okunur, burada sabit yazılmaz
  env_vars    = read_terragrunt_config(find_in_parent_folders("env.hcl"))
  region_vars = read_terragrunt_config(find_in_parent_folders("region.hcl"))

  account_id  = "471112841735"
  environment = local.env_vars.locals.environment
  aws_region  = local.region_vars.locals.aws_region

  # kloia:lab=case policy gereği zorunlu: oluşturma anında konmazsa kaynak silinemez
  common_tags = {
    "kloia:lab" = "case"
    Owner       = "cagatay.turunc"
    Project     = "case-lab"
    Environment = local.environment
    ManagedBy   = "terraform"
  }
}

# Her bileşenin klasörüne provider.tf üretir
generate "provider" {
  path      = "provider.tf"
  if_exists = "overwrite_terragrunt"
  contents  = <<EOF
provider "aws" {
  region              = "${local.aws_region}"
  allowed_account_ids = ["${local.account_id}"]

  default_tags {
    tags = ${jsonencode(local.common_tags)}
  }
}
EOF
}

# State S3'te durur; her bileşenin kendi state dosyası olur
remote_state {
  backend = "s3"
  generate = {
    path      = "backend.tf"
    if_exists = "overwrite_terragrunt"
  }
  config = {
    bucket         = "case-lab-cagatay-tfstate-${local.account_id}"
    key            = "${path_relative_to_include()}/terraform.tfstate"
    region         = local.aws_region
    encrypt        = true
    use_lockfile   = true
    s3_bucket_tags = local.common_tags
  }
}

terraform_version_constraint = ">= 1.10"
