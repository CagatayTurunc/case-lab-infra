data "aws_availability_zones" "available" {
  state = "available"
}

locals {
  azs = slice(data.aws_availability_zones.available.names, 0, var.az_count)
}

module "vpc" {
  source  = "terraform-aws-modules/vpc/aws"
  version = "~> 6.5"

  name = var.name
  cidr = var.cidr
  azs  = local.azs

  # Private: her AZ'ye bir /20 (pod'lar VPC'den IP aldığı için geniş)
  # Public: her AZ'ye bir /24 (sadece load balancer ve NAT için)
  private_subnets = [for i, az in local.azs : cidrsubnet(var.cidr, 4, i)]
  public_subnets  = [for i, az in local.azs : cidrsubnet(var.cidr, 8, i + 48)]

  enable_nat_gateway   = true
  single_nat_gateway   = var.single_nat_gateway
  enable_dns_hostnames = true
  enable_dns_support   = true

  # AWS'nin otomatik oluşturduğu default kaynaklar tag'siz doğar.
  # Policy (NoRetaggingEc2, OnlyLabNetwork) onlara dokunmamıza izin vermez.
  manage_default_security_group = false
  manage_default_network_acl    = false
  manage_default_route_table    = false

  # Kubernetes'in load balancer'ı hangi subnet'e koyacağını bu tag'lerden bilir
  public_subnet_tags = {
    "kubernetes.io/role/elb" = "1"
  }
  private_subnet_tags = {
    "kubernetes.io/role/internal-elb" = "1"
  }
}
