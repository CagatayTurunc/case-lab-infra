variable "name" {
  type = string
}

variable "kubernetes_version" {
  type = string
}

variable "vpc_id" {
  type = string
}

variable "subnet_ids" {
  type = list(string)
}

variable "permissions_boundary_arn" {
  description = "Her IAM rolüne takılacak boundary (policy gereği zorunlu)"
  type        = string
}

variable "node_capacity_type" {
  description = "SPOT (ucuz, kesilebilir) veya ON_DEMAND"
  type        = string
  default     = "SPOT"
}

variable "node_instance_types" {
  description = "Hepsi 2 vCPU / 8 GB; çeşitlilik Spot bulma şansını artırır"
  type        = list(string)
  default     = ["t3a.large", "t3.large", "m6a.large", "m6i.large"]
}

variable "node_min_size" {
  type    = number
  default = 0
}

variable "node_max_size" {
  type    = number
  default = 4
}

variable "node_desired_size" {
  type    = number
  default = 2
}
