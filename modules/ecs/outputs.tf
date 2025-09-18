output "cluster_name" {
  value = aws_ecs_cluster.main.name
}

output "ecr_repo_a_url" {
  value = aws_ecr_repository.nginx_a.repository_url
}

output "ecr_repo_b_url" {
  value = aws_ecr_repository.nginx_b.repository_url
}                       