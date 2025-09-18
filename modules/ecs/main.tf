# ECS Cluster
resource "aws_ecs_cluster" "main" {
  name = "${var.project_name}-cluster"

  tags = {
    Name = "${var.project_name}-cluster"
  }
}

# ECR repositories for our custom images
resource "aws_ecr_repository" "nginx_a" {
  name = "${var.project_name}/nginx-a"
}

resource "aws_ecr_repository" "nginx_b" {
  name = "${var.project_name}/nginx-b"
}

# Security Group for the ECS instances
resource "aws_security_group" "ecs_sg" {
  name        = "${var.project_name}-ecs-sg"
  description = "Allow traffic from ALB"
  vpc_id      = var.vpc_id

  # Allow traffic from the ALB on all ports. ECS will manage the specific container port mappings.
  ingress {
    description     = "Allow traffic from ALB"
    from_port       = 0
    to_port         = 0
    protocol        = "-1"
    security_groups = [var.alb_sg_id]
  }

  # Allow all outbound traffic so instances can pull images and talk to AWS APIs
  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "${var.project_name}-ecs-sg"
  }
}

# Find the latest Amazon Linux 2 ECS-Optimized AMI
data "aws_ami" "ecs_optimized" {
  most_recent = true
  owners      = ["amazon"]

  filter {
    name   = "name"
    values = ["amzn2-ami-ecs-hvm-*-x86_64-ebs"]
  }
}

# Launch Template for the EC2 instances
resource "aws_launch_template" "ecs_lt" {
  name_prefix   = "${var.project_name}-ecs-"
  image_id      = data.aws_ami.ecs_optimized.id
  instance_type = "t2.micro" # Free Tier eligible

  iam_instance_profile {
    name = var.ecs_instance_profile_name
  }

  network_interfaces {
    associate_public_ip_address = false # Instances are in private subnets
    security_groups             = [aws_security_group.ecs_sg.id]
  }

  # This script registers the instance with our specific ECS cluster
  user_data = base64encode(<<-EOF
    #!/bin/bash
    echo ECS_CLUSTER=${aws_ecs_cluster.main.name} >> /etc/ecs/ecs.config
  EOF
  )

  tag_specifications {
    resource_type = "instance"
    tags = {
      Name = "${var.project_name}-ecs-instance"
    }
  }
}

# Auto Scaling Group for the EC2 instances
resource "aws_autoscaling_group" "ecs_asg" {
  name                = "${var.project_name}-ecs-asg"
  vpc_zone_identifier = var.private_app_subnet_ids
  desired_capacity    = 2
  min_size            = 1
  max_size            = 3

  launch_template {
    id      = aws_launch_template.ecs_lt.id
    version = "$Latest"
  }

   tag {
    key                 = "Name"
    value               = "${var.project_name}-ecs-instance"
    propagate_at_launch = true
  }
}

# Task Definition for nginx-a
resource "aws_ecs_task_definition" "nginx_a" {
  family                   = "${var.project_name}-nginx-a"
  network_mode             = "awsvpc"
  requires_compatibilities = ["EC2"]
  cpu                      = 256 # 0.25 vCPU
  memory                   = 512 # 512 MiB
  execution_role_arn       = var.ecs_task_execution_role_arn

  container_definitions = jsonencode([
    {
      name      = "nginx-a"
      image     = aws_ecr_repository.nginx_a.repository_url
      cpu       = 256
      memory    = 512
      essential = true
      portMappings = [
        {
          containerPort = 80
          hostPort      = 80
        }
      ]
      logConfiguration = {
        logDriver = "awslogs"
        options = {
          "awslogs-group"         = "/ecs/${var.project_name}/nginx-a"
          "awslogs-region"        = "us-east-1" # Specify your region
          "awslogs-stream-prefix" = "ecs"
        }
      }
    }
  ])

  tags = {
    Name = "${var.project_name}-nginx-a-task"
  }
}

# Task Definition for nginx-b
resource "aws_ecs_task_definition" "nginx_b" {
  family                   = "${var.project_name}-nginx-b"
  network_mode             = "awsvpc"
  requires_compatibilities = ["EC2"]
  cpu                      = 256
  memory                   = 512
  execution_role_arn       = var.ecs_task_execution_role_arn

  container_definitions = jsonencode([
    {
      name      = "nginx-b"
      image     = aws_ecr_repository.nginx_b.repository_url
      cpu       = 256
      memory    = 512
      essential = true
      portMappings = [
        {
          containerPort = 80
          hostPort      = 80
        }
      ]
      logConfiguration = {
        logDriver = "awslogs"
        options = {
          "awslogs-group"         = "/ecs/${var.project_name}/nginx-b"
          "awslogs-region"        = "us-east-1" # Specify your region
          "awslogs-stream-prefix" = "ecs"
        }
      }
    }
  ])

  tags = {
    Name = "${var.project_name}-nginx-b-task"
  }
}

# --------------------------------------------------------------------------------------------------
# ECS Services
# --------------------------------------------------------------------------------------------------

# Service for nginx-a
resource "aws_ecs_service" "nginx_a" {
  name            = "${var.project_name}-nginx-a-service"
  cluster         = aws_ecs_cluster.main.id
  task_definition = aws_ecs_task_definition.nginx_a.arn
  desired_count   = 1
  launch_type     = "EC2"

  network_configuration {
    subnets         = var.private_app_subnet_ids
    security_groups = [aws_security_group.ecs_sg.id]
  }

  load_balancer {
    target_group_arn = var.target_group_a_arn
    container_name   = "nginx-a"
    container_port   = 80
  }

  # This ensures the ASG has time to scale up before the service tries to place tasks
  depends_on = [aws_autoscaling_group.ecs_asg]
}

# Service for nginx-b
resource "aws_ecs_service" "nginx_b" {
  name            = "${var.project_name}-nginx-b-service"
  cluster         = aws_ecs_cluster.main.id
  task_definition = aws_ecs_task_definition.nginx_b.arn
  desired_count   = 1
  launch_type     = "EC2"

  network_configuration {
    subnets         = var.private_app_subnet_ids
    security_groups = [aws_security_group.ecs_sg.id]
  }

  load_balancer {
    target_group_arn = var.target_group_b_arn
    container_name   = "nginx-b"
    container_port   = 80
  }

  depends_on = [aws_autoscaling_group.ecs_asg]
}

# Create the CloudWatch log groups for the ECS services
resource "aws_cloudwatch_log_group" "nginx_a" {
  name = "/ecs/${var.project_name}/nginx-a"
}

resource "aws_cloudwatch_log_group" "nginx_b" {
  name = "/ecs/${var.project_name}/nginx-b"
}