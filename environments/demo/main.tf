module "vpc" {
  source = "../../modules/vpc"

  aws_region   = var.aws_region
  project_name = var.project_name

  vpc_cidr                 = "10.0.0.0/16"
  public_subnet_cidr       = "10.0.1.0/24"
  private_app_subnet_cidr  = "10.0.2.0/24"
  private_data_subnet_cidr = "10.0.3.0/24"
}

module "lambda_s3_api" {
  source = "../../modules/lambda_s3_api"

  project_name              = var.project_name
  lambda_execution_role_arn = module.iam.lambda_execution_role_arn
}

module "iam" {
  source        = "../../modules/iam"
  project_name  = var.project_name
  s3_bucket_arn = module.lambda_s3_api.s3_bucket_arn
}

module "alb" {
  source = "../../modules/alb"

  project_name      = var.project_name
  vpc_id            = module.vpc.vpc_id
  public_subnet_ids = [module.vpc.public_subnet_id]
}

module "ecs" {
  source = "../../modules/ecs"

  project_name                  = var.project_name
  vpc_id                        = module.vpc.vpc_id
  private_app_subnet_ids        = [module.vpc.private_app_subnet_id]
  ecs_instance_profile_name     = module.iam.ecs_instance_profile_name
  alb_sg_id                     = module.alb.alb_sg_id
  
  # ADD THESE NEW LINES
  ecs_task_execution_role_arn = module.iam.ecs_task_execution_role_arn
  target_group_a_arn          = module.alb.target_group_a_arn
  target_group_b_arn          = module.alb.target_group_b_arn
}


