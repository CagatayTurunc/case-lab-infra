# root.hcl'deki default_tags değerlerini okur
data "aws_default_tags" "current" {}

module "eks" {
  source  = "terraform-aws-modules/eks/aws"
  version = "~> 21.0"

  name               = var.name
  kubernetes_version = var.kubernetes_version

  vpc_id     = var.vpc_id
  subnet_ids = var.subnet_ids

  endpoint_public_access                   = true
  enable_cluster_creator_admin_permissions = true

  # Policy: case-lab-* isim ve boundary şartı
  iam_role_name                 = "case-lab-eks-cluster"
  iam_role_use_name_prefix      = false
  iam_role_permissions_boundary = var.permissions_boundary_arn

  # Primary SG tag'siz doğar, sonradan tag'lenemez
  create_primary_security_group_tags = false

  create_kms_key    = false
  encryption_config = null

  create_cloudwatch_log_group = false
  enabled_log_types           = []

  # Boundary eks-auth'a izin vermediği için Pod Identity yerine IRSA
  enable_irsa = true

  # Boundary eks:CreateAddon'a izin vermiyor. vpc-cni, kube-proxy ve coredns
  # EKS addon'u olarak değil, bootstrap/ klasöründen kurulur (self-managed).
  addons = {}

  eks_managed_node_groups = {
    default = {
      name           = "case-lab-default"
      ami_type       = "AL2023_x86_64_STANDARD"
      capacity_type  = var.node_capacity_type
      instance_types = var.node_instance_types

      min_size     = var.node_min_size
      max_size     = var.node_max_size
      desired_size = var.node_desired_size

      # default_tags EC2 ve disklere geçmez, burada verilir
      launch_template_tags = data.aws_default_tags.current.tags

      iam_role_name                 = "case-lab-eks-node"
      iam_role_use_name_prefix      = false
      iam_role_permissions_boundary = var.permissions_boundary_arn
    }
  }
}
