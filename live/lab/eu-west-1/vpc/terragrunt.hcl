include "root" {
  path = find_in_parent_folders("root.hcl")
}

terraform {
  source = "${get_repo_root()}/modules/vpc"
}

inputs = {
  name = "case-lab-cagatay-vpc"
  cidr = "10.20.0.0/16"
}
