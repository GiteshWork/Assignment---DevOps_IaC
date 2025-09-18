variable "project_name" {
  type = string
}

variable "vpc_id" {
  type = string
}

variable "private_app_subnet_ids" {
  type    = list(string)
  description = "ECS instances should be in private subnets"
}

variable "ecs_instance_profile_name" {
  type = string
}

variable "alb_sg_id" {
  description = "Security group of the ALB to allow traffic from"
  type        = string
}

# ADD THESE to modules/ecs/variables.tf

variable "ecs_task_execution_role_arn" {
  description = "The ARN of the IAM role for ECS task execution."
  type        = string
}

variable "target_group_a_arn" {
  description = "ARN of the target group for nginx-a"
  type        = string
}

variable "target_group_b_arn" {
  description = "ARN of the target group for nginx-b"
  type        = string
}