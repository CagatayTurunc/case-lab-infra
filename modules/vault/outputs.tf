output "role_arn" {
  value = aws_iam_role.vault.arn
}

output "table_name" {
  value = aws_dynamodb_table.storage.name
}

output "kms_alias" {
  value = aws_kms_alias.unseal.name
}
