variable "role_name" {
  description = "IAM rolü (policy gereği case-lab- ile başlamalı)"
  type        = string
}

variable "cluster_name" {
  type = string
}

variable "oidc_provider_arn" {
  description = "EKS cluster'ının OIDC provider'ı"
  type        = string
}

variable "service_account" {
  description = "Rolü üstlenebilecek ServiceAccount, <namespace>:<ad>"
  type        = string
  default     = "kube-system:cluster-autoscaler"
}

variable "permissions_boundary_arn" {
  type = string
}
