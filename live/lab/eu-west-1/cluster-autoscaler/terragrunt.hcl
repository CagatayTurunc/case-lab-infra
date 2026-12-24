include "root" {
  path = find_in_parent_folders("root.hcl")
}

terraform {
  source = "${get_repo_root()}/modules/cluster-autoscaler"
}

# Rolün güven ayarı cluster'ın OIDC adresine bağlı. Cluster yeniden kurulursa bu da apply edilmeli.
dependency "eks" {
  config_path = "../eks"
}

inputs = {
  role_name                = "case-lab-cluster-autoscaler"
  cluster_name             = dependency.eks.outputs.cluster_name
  oidc_provider_arn        = dependency.eks.outputs.oidc_provider_arn
  permissions_boundary_arn = "arn:aws:iam::471112841735:policy/kloian-case-lab-boundary"
}
