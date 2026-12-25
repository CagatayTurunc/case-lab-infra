include "root" {
  path = find_in_parent_folders("root.hcl")
}

terraform {
  source = "${get_repo_root()}/modules/cloudflare"
}

# Yetki CLOUDFLARE_API_TOKEN ortam değişkeninden okunur, koda yazılmaz
generate "cloudflare_provider" {
  path      = "provider_cloudflare.tf"
  if_exists = "overwrite_terragrunt"
  contents  = <<EOT
provider "cloudflare" {}
EOT
}

inputs = {
  domain         = "cagataycase.dpdns.org"
  tunnel_name    = "case-lab-cagatay"
  origin_service = "http://traefik.traefik.svc.cluster.local:80"
}
