# infra reposundaki GitHub Actions için iki rol:
#   plan  -> pull request'te çalışır, sadece okur
#   apply -> main'e merge sonrası çalışır, ECR ve VPC'yi değiştirebilir ama silemez
# IAM ve EKS burada yok: boundary IAM rolü oluşturmaya izin vermiyor.

data "aws_iam_openid_connect_provider" "github" {
  url = "https://token.actions.githubusercontent.com"
}

locals {
  # Hangi GitHub olayı hangi rolü üstlenebilir
  subjects = {
    plan  = "${var.github_subject_prefix}:pull_request"
    apply = "${var.github_subject_prefix}:ref:refs/heads/main"
  }

  policies = {
    plan  = data.aws_iam_policy_document.plan.json
    apply = data.aws_iam_policy_document.apply.json
  }

  # Sadece pipeline'ın yönettiği bileşenlerin state dosyaları
  state_objects = [for p in var.state_prefixes : "${var.state_bucket_arn}/${p}/*"]
}

data "aws_iam_policy_document" "trust" {
  for_each = local.subjects

  statement {
    actions = ["sts:AssumeRoleWithWebIdentity"]

    principals {
      type        = "Federated"
      identifiers = [data.aws_iam_openid_connect_provider.github.arn]
    }

    condition {
      test     = "StringEquals"
      variable = "token.actions.githubusercontent.com:aud"
      values   = ["sts.amazonaws.com"]
    }

    condition {
      test     = "StringEquals"
      variable = "token.actions.githubusercontent.com:sub"
      values   = [each.value]
    }
  }
}

data "aws_iam_policy_document" "plan" {
  statement {
    sid       = "ListState"
    actions   = ["s3:ListBucket"]
    resources = [var.state_bucket_arn]
  }

  statement {
    sid       = "ReadState"
    actions   = ["s3:GetObject"]
    resources = local.state_objects
  }

  statement {
    sid       = "ReadNetwork"
    actions   = ["ec2:Describe*"]
    resources = ["*"]
  }

  statement {
    sid = "ReadRepositories"
    actions = [
      "ecr:DescribeRepositories",
      "ecr:GetLifecyclePolicy",
      "ecr:GetRepositoryPolicy",
      "ecr:ListTagsForResource",
    ]
    resources = [var.ecr_repository_arn_pattern]
  }
}

data "aws_iam_policy_document" "apply" {
  # plan'ın okuma izinleri + aşağıdakiler
  source_policy_documents = [data.aws_iam_policy_document.plan.json]

  # DeleteObject sadece kilit dosyası (.tflock) için
  statement {
    sid       = "WriteState"
    actions   = ["s3:PutObject"]
    resources = local.state_objects
  }

  statement {
    sid       = "ReleaseStateLock"
    actions   = ["s3:DeleteObject"]
    resources = [for o in local.state_objects : "${o}.tflock"]
  }

  statement {
    sid = "ManageRepositories"
    actions = [
      "ecr:CreateRepository",
      "ecr:PutImageScanningConfiguration",
      "ecr:PutImageTagMutability",
      "ecr:PutLifecyclePolicy",
      "ecr:TagResource",
      "ecr:UntagResource",
    ]
    resources = [var.ecr_repository_arn_pattern]
  }

  # Bilerek Delete* yok: silme işlemi terminalden, elle yapılır
  statement {
    sid = "ManageNetwork"
    actions = [
      "ec2:AllocateAddress",
      "ec2:AssociateRouteTable",
      "ec2:AttachInternetGateway",
      "ec2:CreateInternetGateway",
      "ec2:CreateNatGateway",
      "ec2:CreateRoute",
      "ec2:CreateRouteTable",
      "ec2:CreateSubnet",
      "ec2:CreateTags",
      "ec2:CreateVpc",
      "ec2:ModifySubnetAttribute",
      "ec2:ModifyVpcAttribute",
    ]
    resources = ["*"]
  }
}

resource "aws_iam_role" "this" {
  for_each = local.subjects

  name                 = "${var.role_name_prefix}-${each.key}"
  assume_role_policy   = data.aws_iam_policy_document.trust[each.key].json
  permissions_boundary = var.permissions_boundary_arn
}

resource "aws_iam_role_policy" "this" {
  for_each = local.policies

  name   = "terraform-${each.key}"
  role   = aws_iam_role.this[each.key].name
  policy = each.value
}
