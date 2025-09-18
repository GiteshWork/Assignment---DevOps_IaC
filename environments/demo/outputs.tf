output "vpc_id" {
  description = "VPC ID"
  value       = module.vpc.vpc_id
}

output "public_subnet_id" {
  description = "Public Subnet ID"
  value       = module.vpc.public_subnet_id
}

output "private_app_subnet_id" {
  description = "Private App Subnet ID"
  value       = module.vpc.private_app_subnet_id
}