variable "role_name" {
  description = "Rol adı (policy gereği case-lab- ile başlamalı)"
  type        = string
}

variable "github_subject_prefix" {
  description = "GitHub'ın reponun kimliği için kullandığı değer (sub_claim_prefix)"
  type        = string
}

variable "ecr_repository_arn_pattern" {
  description = "Push yapılabilecek ECR depoları"
  type        = string
}

variable "permissions_boundary_arn" {
  type = string
}
