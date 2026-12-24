output "role_arn" {
  value = aws_iam_role.controller.arn
}

output "prefix_list_id" {
  description = "gitops/traefik/values.yaml içine yazılır"
  value       = aws_ec2_managed_prefix_list.allowed.id
}
