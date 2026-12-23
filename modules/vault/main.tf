# Vault'un AWS tarafı: kilit açma anahtarı (KMS), veri deposu (DynamoDB) ve IAM rolü.
# Vault'un kendisi cluster'a ArgoCD ile kurulur (microservices-demo/gitops).

# Vault her açılışta kilidini bu anahtarla kendisi açar (auto-unseal).
# Anahtar silinirse Vault'taki veri bir daha okunamaz.
resource "aws_kms_key" "unseal" {
  description             = "Vault auto-unseal (${var.name})"
  enable_key_rotation     = true
  deletion_window_in_days = 7
}

resource "aws_kms_alias" "unseal" {
  name          = "alias/${var.name}"
  target_key_id = aws_kms_key.unseal.key_id
}

# Vault'un şifreli verisi. EBS diski yerine tablo: node başka AZ'de açılsa da erişilir.
# Anahtar isimleri (Path, Key) Vault'un beklediği şema.
resource "aws_dynamodb_table" "storage" {
  name         = var.name
  billing_mode = "PAY_PER_REQUEST"
  hash_key     = "Path"
  range_key    = "Key"

  attribute {
    name = "Path"
    type = "S"
  }

  attribute {
    name = "Key"
    type = "S"
  }
}

locals {
  # arn:aws:iam::<hesap>:oidc-provider/<adres> -> <adres>
  oidc_issuer = split("oidc-provider/", var.oidc_provider_arn)[1]
}

# IRSA: bu rolü sadece vault namespace'indeki vault ServiceAccount'u üstlenebilir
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

data "aws_iam_policy_document" "vault" {
  statement {
    sid       = "Unseal"
    actions   = ["kms:Encrypt", "kms:Decrypt", "kms:DescribeKey"]
    resources = [aws_kms_key.unseal.arn]
  }

  # Tabloyu Terraform oluşturur; Vault sadece içindeki kayıtları okur ve yazar
  statement {
    sid = "Storage"
    actions = [
      "dynamodb:DescribeTable",
      "dynamodb:GetItem",
      "dynamodb:Query",
      "dynamodb:PutItem",
      "dynamodb:UpdateItem",
      "dynamodb:DeleteItem",
      "dynamodb:BatchWriteItem",
    ]
    resources = [aws_dynamodb_table.storage.arn]
  }
}

resource "aws_iam_role" "vault" {
  name                 = var.role_name
  assume_role_policy   = data.aws_iam_policy_document.trust.json
  permissions_boundary = var.permissions_boundary_arn
}

resource "aws_iam_role_policy" "vault" {
  name   = "vault"
  role   = aws_iam_role.vault.name
  policy = data.aws_iam_policy_document.vault.json
}
