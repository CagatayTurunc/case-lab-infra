variable "name" {
  description = "VPC adı (case-lab- ile başlamalı)"
  type        = string
}

variable "cidr" {
  description = "VPC CIDR bloğu"
  type        = string
}

variable "az_count" {
  description = "Kullanılacak availability zone sayısı (EKS için en az 2)"
  type        = number
  default     = 3
}

variable "single_nat_gateway" {
  description = "Maliyet için tek NAT Gateway kullan"
  type        = bool
  default     = true
}
