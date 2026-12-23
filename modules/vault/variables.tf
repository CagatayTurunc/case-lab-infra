variable "name" {
  description = "DynamoDB tablosu ve KMS alias adı (policy gereği case-lab- ile başlamalı)"
  type        = string
}

variable "role_name" {
  description = "Vault'un IAM rolü (case-lab- ile başlamalı)"
  type        = string
}

variable "oidc_provider_arn" {
  description = "EKS cluster'ının OIDC provider'ı"
  type        = string
}

variable "service_account" {
  description = "Rolü üstlenebilecek ServiceAccount, <namespace>:<ad>"
  type        = string
  default     = "vault:vault"
}

variable "permissions_boundary_arn" {
  type = string
}
