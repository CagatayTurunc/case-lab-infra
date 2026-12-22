variable "prefix" {
  description = "Depo öneki (policy gereği case-lab- ile başlamalı)"
  type        = string
}

variable "services" {
  description = "Her biri için bir ECR deposu açılacak servisler"
  type        = set(string)
}

variable "keep_last" {
  description = "Depo başına saklanacak image sayısı"
  type        = number
  default     = 5
}
