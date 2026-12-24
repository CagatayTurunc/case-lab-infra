include "root" {
  path = find_in_parent_folders("root.hcl")
}

terraform {
  source = "${get_repo_root()}/modules/lb-controller"
}

# Rolün güven ayarı cluster'ın OIDC adresine bağlı. Cluster yeniden kurulursa bu da apply edilmeli.
dependency "eks" {
  config_path = "../eks"
}

inputs = {
  role_name                = "case-lab-lb-controller"
  cluster_name             = dependency.eks.outputs.cluster_name
  region                   = "eu-west-1"
  account_id               = "471112841735"
  oidc_provider_arn        = dependency.eks.outputs.oidc_provider_arn
  permissions_boundary_arn = "arn:aws:iam::471112841735:policy/kloian-case-lab-boundary"
  load_balancer_name       = "case-lab-cagatay"
  prefix_list_name         = "case-lab-cagatay-allowed"

  # IP repoya yazılmaz: ALLOWED_CIDRS="1.2.3.4/32,5.6.7.8/32". Verilmezse liste boşalır, kimse giremez.
  allowed_cidrs = compact(split(",", get_env("ALLOWED_CIDRS", "")))
}
