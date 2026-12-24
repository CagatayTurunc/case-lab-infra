variable "role_name" {
  description = "IAM rolü (policy gereği case-lab- ile başlamalı)"
  type        = string
}

variable "cluster_name" {
  type = string
}

variable "region" {
  type = string
}

variable "account_id" {
  type = string
}

variable "oidc_provider_arn" {
  description = "EKS cluster'ının OIDC provider'ı"
  type        = string
}

variable "service_account" {
  description = "Rolü üstlenebilecek ServiceAccount, <namespace>:<ad>"
  type        = string
  default     = "kube-system:aws-load-balancer-controller"
}

variable "permissions_boundary_arn" {
  type = string
}

variable "load_balancer_name" {
  description = "Traefik'in load balancer'ı; gitops/traefik/values.yaml'daki adla aynı olmalı"
  type        = string
}

variable "prefix_list_name" {
  type = string
}

variable "allowed_cidrs" {
  description = "Siteye girebilecek IPv4 adresleri, örn. 203.0.113.10/32. En fazla 5."
  type        = list(string)
  default     = []

  validation {
    condition     = length(var.allowed_cidrs) <= 5 && alltrue([for c in var.allowed_cidrs : can(cidrhost(c, 0)) && !endswith(c, "/0")])
    error_message = "En fazla 5 geçerli CIDR verilebilir. Herkese açan /0 kabul edilmez."
  }
}
