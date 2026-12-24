# AWS Load Balancer Controller'ın (LBC) AWS yetkisi ve siteye girebilecek IP listesi.
# Controller cluster'a ArgoCD ile kurulur (microservices-demo/gitops/apps/aws-load-balancer-controller.yaml).
# Yetkiler resmi iam_policy.json'dan (v3.8.0) daraltıldı: sadece NLB, sadece bu cluster'ın kaynakları.

locals {
  # arn:aws:iam::<hesap>:oidc-provider/<adres> -> <adres>
  oidc_issuer = split("oidc-provider/", var.oidc_provider_arn)[1]
  elb_arn     = "arn:aws:elasticloadbalancing:${var.region}:${var.account_id}"
  ec2_arn     = "arn:aws:ec2:${var.region}:${var.account_id}"
}

# IRSA: bu rolü sadece var.service_account'taki ServiceAccount üstlenebilir
data "aws_iam_policy_document" "trust" {
  statement {
    actions = ["sts:AssumeRoleWithWebIdentity"]

    principals {
      type        = "Federated"
      identifiers = [var.oidc_provider_arn]
    }

    condition {
      test     = "StringEquals"
      variable = "${local.oidc_issuer}:aud"
      values   = ["sts.amazonaws.com"]
    }

    condition {
      test     = "StringEquals"
      variable = "${local.oidc_issuer}:sub"
      values   = ["system:serviceaccount:${var.service_account}"]
    }
  }
}

data "aws_iam_policy_document" "controller" {
  statement {
    sid = "Read"
    actions = [
      "ec2:DescribeAccountAttributes",
      "ec2:DescribeAddresses",
      "ec2:DescribeAvailabilityZones",
      "ec2:DescribeInstances",
      "ec2:DescribeInternetGateways",
      "ec2:DescribeNetworkInterfaces",
      "ec2:DescribeRouteTables",
      "ec2:DescribeSecurityGroups",
      "ec2:DescribeSubnets",
      "ec2:DescribeTags",
      "ec2:DescribeVpcPeeringConnections",
      "ec2:DescribeVpcs",
      "ec2:GetSecurityGroupsForVpc",
      "ec2:ValidateSecurityGroupQuotasForInterface",
      "elasticloadbalancing:Describe*",
    ]
    resources = ["*"]
  }

  statement {
    sid       = "ServiceLinkedRole"
    actions   = ["iam:CreateServiceLinkedRole"]
    resources = ["*"]

    condition {
      test     = "StringEquals"
      variable = "iam:AWSServiceName"
      values   = ["elasticloadbalancing.amazonaws.com"]
    }
  }

  # Load balancer'ın kendi security group'ları
  statement {
    sid       = "CreateSecurityGroup"
    actions   = ["ec2:CreateSecurityGroup"]
    resources = ["*"]
  }

  statement {
    sid       = "TagNewSecurityGroup"
    actions   = ["ec2:CreateTags"]
    resources = ["${local.ec2_arn}:security-group/*"]

    condition {
      test     = "StringEquals"
      variable = "ec2:CreateAction"
      values   = ["CreateSecurityGroup"]
    }

    condition {
      test     = "StringEquals"
      variable = "aws:RequestTag/elbv2.k8s.aws/cluster"
      values   = [var.cluster_name]
    }
  }

  statement {
    sid = "ManageOwnSecurityGroup"
    actions = [
      "ec2:CreateTags",
      "ec2:DeleteTags",
      "ec2:DeleteSecurityGroup",
    ]
    resources = ["${local.ec2_arn}:security-group/*"]

    condition {
      test     = "StringEquals"
      variable = "aws:ResourceTag/elbv2.k8s.aws/cluster"
      values   = [var.cluster_name]
    }
  }

  # Node security group'una "load balancer'dan gelen trafik" kuralını da ekler.
  # Hesap paylaşımlı: resmi policy bütün SG'lere izin veriyor, burada sadece lab'ın SG'leri.
  statement {
    sid = "SecurityGroupRules"
    actions = [
      "ec2:AuthorizeSecurityGroupIngress",
      "ec2:RevokeSecurityGroupIngress",
    ]
    resources = ["${local.ec2_arn}:security-group/*"]

    condition {
      test     = "StringEquals"
      variable = "aws:ResourceTag/kloia:lab"
      values   = ["case"]
    }
  }

  statement {
    sid = "CreateLoadBalancer"
    actions = [
      "elasticloadbalancing:CreateLoadBalancer",
      "elasticloadbalancing:CreateTargetGroup",
    ]
    resources = ["*"]

    condition {
      test     = "StringEquals"
      variable = "aws:RequestTag/elbv2.k8s.aws/cluster"
      values   = [var.cluster_name]
    }
  }

  statement {
    sid     = "TagNewLoadBalancer"
    actions = ["elasticloadbalancing:AddTags"]
    resources = [
      "${local.elb_arn}:loadbalancer/net/*",
      "${local.elb_arn}:targetgroup/*",
    ]

    condition {
      test     = "StringEquals"
      variable = "elasticloadbalancing:CreateAction"
      values   = ["CreateLoadBalancer", "CreateTargetGroup"]
    }

    condition {
      test     = "StringEquals"
      variable = "aws:RequestTag/elbv2.k8s.aws/cluster"
      values   = [var.cluster_name]
    }
  }

  # Sadece bu cluster'ın açtığı load balancer ve hedef gruplar
  statement {
    sid = "ManageOwnLoadBalancer"
    actions = [
      "elasticloadbalancing:AddTags",
      "elasticloadbalancing:RemoveTags",
      "elasticloadbalancing:ModifyLoadBalancerAttributes",
      "elasticloadbalancing:SetIpAddressType",
      "elasticloadbalancing:SetSecurityGroups",
      "elasticloadbalancing:SetSubnets",
      "elasticloadbalancing:DeleteLoadBalancer",
      "elasticloadbalancing:ModifyTargetGroup",
      "elasticloadbalancing:ModifyTargetGroupAttributes",
      "elasticloadbalancing:DeleteTargetGroup",
      "elasticloadbalancing:RegisterTargets",
      "elasticloadbalancing:DeregisterTargets",
    ]
    resources = [
      "${local.elb_arn}:loadbalancer/net/*",
      "${local.elb_arn}:targetgroup/*",
    ]

    condition {
      test     = "StringEquals"
      variable = "aws:ResourceTag/elbv2.k8s.aws/cluster"
      values   = [var.cluster_name]
    }
  }

  # Listener'lar isimle sınırlı. Bu yüzden load balancer'ın adı sabit verilir (gitops/traefik/values.yaml).
  statement {
    sid = "ManageListeners"
    actions = [
      "elasticloadbalancing:CreateListener",
      "elasticloadbalancing:DeleteListener",
      "elasticloadbalancing:ModifyListener",
      "elasticloadbalancing:ModifyListenerAttributes",
      "elasticloadbalancing:AddTags",
      "elasticloadbalancing:RemoveTags",
    ]
    resources = [
      "${local.elb_arn}:loadbalancer/net/${var.load_balancer_name}/*",
      "${local.elb_arn}:listener/net/${var.load_balancer_name}/*",
    ]
  }
}

resource "aws_iam_role" "controller" {
  name                 = var.role_name
  assume_role_policy   = data.aws_iam_policy_document.trust.json
  permissions_boundary = var.permissions_boundary_arn
}

resource "aws_iam_role_policy" "controller" {
  name   = "lb-controller"
  role   = aws_iam_role.controller.name
  policy = data.aws_iam_policy_document.controller.json
}

# Siteye girebilecek IP'ler. microservices-demo herkese açık olduğu için IP oraya yazılmaz,
# orada sadece bu listenin ID'si durur. Liste boşsa kimse giremez.
resource "aws_ec2_managed_prefix_list" "allowed" {
  name           = var.prefix_list_name
  address_family = "IPv4"
  max_entries    = 5

  dynamic "entry" {
    for_each = toset(var.allowed_cidrs)
    content {
      cidr        = entry.value
      description = "Site erisimi"
    }
  }
}
