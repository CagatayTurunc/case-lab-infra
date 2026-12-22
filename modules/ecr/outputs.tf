output "registry_prefix" {
  description = "Helm values.yaml içindeki images.repository değeri"
  value       = trimsuffix(values(aws_ecr_repository.this)[0].repository_url, "/${keys(aws_ecr_repository.this)[0]}")
}
