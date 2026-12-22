include "root" {
  path = find_in_parent_folders("root.hcl")
}

terraform {
  source = "${get_repo_root()}/modules/eks"
}

# VPC'nin çıktılarını otomatik alır; mock değerler sadece plan/validate içindir
dependency "vpc" {
  config_path = "../vpc"

  mock_outputs = {
    vpc_id          = "vpc-mock"
    private_subnets = ["subnet-mock-a", "subnet-mock-b", "subnet-mock-c"]
  }
  mock_outputs_allowed_terraform_commands = ["validate", "plan"]
}

inputs = {
  name                     = "case-lab-cagatay-eks"
  kubernetes_version       = "1.37"
  vpc_id                   = dependency.vpc.outputs.vpc_id
  subnet_ids               = dependency.vpc.outputs.private_subnets
  permissions_boundary_arn = "arn:aws:iam::471112841735:policy/kloian-case-lab-boundary"
}
