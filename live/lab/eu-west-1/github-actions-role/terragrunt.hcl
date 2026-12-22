include "root" {
  path = find_in_parent_folders("root.hcl")
}

terraform {
  source = "${get_repo_root()}/modules/github-actions-role"
}

inputs = {
  role_name                  = "case-lab-github-actions"
  github_subject_prefix      = "repo:CagatayTurunc@200761732/microservices-demo@1506670217"
  ecr_repository_arn_pattern = "arn:aws:ecr:eu-west-1:471112841735:repository/case-lab-cagatay/*"
  permissions_boundary_arn   = "arn:aws:iam::471112841735:policy/kloian-case-lab-boundary"
}
