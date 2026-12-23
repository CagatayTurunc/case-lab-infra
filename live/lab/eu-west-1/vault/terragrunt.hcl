include "root" {
  path = find_in_parent_folders("root.hcl")
}

terraform {
  source = "${get_repo_root()}/modules/vault"
}

# Rolün güven ayarı cluster'ın OIDC adresine bağlı. Cluster yeniden kurulursa bu da apply edilmeli.
dependency "eks" {
  config_path = "../eks"
}

inputs = {
  name                     = "case-lab-cagatay-vault"
  role_name                = "case-lab-vault"
  oidc_provider_arn        = dependency.eks.outputs.oidc_provider_arn
  permissions_boundary_arn = "arn:aws:iam::471112841735:policy/kloian-case-lab-boundary"
}
