variable "role_name_prefix" {
  description = "Rol adı öneki (policy gereği case-lab- ile başlamalı); sonuna -plan ve -apply eklenir"
  type        = string
}

variable "github_subject_prefix" {
  description = "GitHub'ın infra reposu için kullandığı kimlik (sub_claim_prefix)"
  type        = string

  validation {
    condition     = can(regex("^repo:[^/:*]+/[^/:*]+$", var.github_subject_prefix))
    error_message = "repo:<sahip>/<repo> biçiminde olmalı ve * içermemeli."
  }
}

variable "state_bucket_arn" {
  type = string
}

variable "state_prefixes" {
  description = "Pipeline'ın erişebileceği state klasörleri"
  type        = list(string)
}

variable "ecr_repository_arn_pattern" {
  type = string
}

variable "permissions_boundary_arn" {
  type = string
}
