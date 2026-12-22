include "root" {
  path = find_in_parent_folders("root.hcl")
}

terraform {
  source = "${get_repo_root()}/modules/terraform-ci-roles"
}

inputs = {
  role_name_prefix = "case-lab-terraform"

  # gh api repos/CagatayTurunc/case-lab-infra/actions/oidc/customization/sub
  github_subject_prefix = "repo:CagatayTurunc@200761732/case-lab-infra@1506567048"

  state_bucket_arn = "arn:aws:s3:::case-lab-cagatay-tfstate-471112841735"
  state_prefixes   = ["lab/eu-west-1/ecr", "lab/eu-west-1/vpc"]

  ecr_repository_arn_pattern = "arn:aws:ecr:eu-west-1:471112841735:repository/case-lab-cagatay/*"
  permissions_boundary_arn   = "arn:aws:iam::471112841735:policy/kloian-case-lab-boundary"
}
