variable "aws_region" {
  description = "The AWS region to create resources in."
  type        = string
}

variable "project_name" {
  description = "The name of the project, used for tagging."
  type        = string
}

variable "vpc_cidr" {
  description = "The CIDR block for the VPC."
  type        = string
}

variable "public_subnet_cidr" {
  description = "The CIDR block for the public subnet."
  type        = string
}

variable "private_app_subnet_cidr" {
  description = "The CIDR block for the private application subnet."
  type        = string
}

variable "private_data_subnet_cidr" {
  description = "The CIDR block for the private data subnet."
  type        = string
}