# --------------------------------------------------------------------------------------------------
# S3 Bucket for Uploads
# --------------------------------------------------------------------------------------------------
resource "aws_s3_bucket" "uploads" {
  # Bucket names must be globally unique, so we add a random suffix
  bucket_prefix = "${var.project_name}-uploads-"

  tags = {
    Name = "${var.project_name}-uploads-bucket"
  }
}

# Block all public access to the bucket
resource "aws_s3_bucket_public_access_block" "uploads_public_access" {
  bucket = aws_s3_bucket.uploads.id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

# --------------------------------------------------------------------------------------------------
# Lambda Function and Deployment Package
# --------------------------------------------------------------------------------------------------

# This data source zips our python code so we can upload it to Lambda
data "archive_file" "lambda_zip" {
  type        = "zip"
  source_dir  = "${path.module}/../../lambda/file-uploader"
  output_path = "${path.module}/../../lambda/file-uploader.zip"
}

resource "aws_lambda_function" "file_uploader" {
  function_name = "${var.project_name}-file-uploader"
  role          = var.lambda_execution_role_arn
  handler       = "main.handler" # File is 'main.py', function is 'handler'
  runtime       = "python3.9"

  filename         = data.archive_file.lambda_zip.output_path
  source_code_hash = data.archive_file.lambda_zip.output_base64sha256

  environment {
    variables = {
      S3_BUCKET_NAME = aws_s3_bucket.uploads.id
    }
  }

  tags = {
    Name = "${var.project_name}-file-uploader"
  }
}

# --------------------------------------------------------------------------------------------------
# API Gateway (HTTP API)
# --------------------------------------------------------------------------------------------------
resource "aws_apigatewayv2_api" "http_api" {
  name          = "${var.project_name}-file-api"
  protocol_type = "HTTP"
}

resource "aws_apigatewayv2_stage" "default" {
  api_id      = aws_apigatewayv2_api.http_api.id
  name        = "$default"
  auto_deploy = true
}

resource "aws_apigatewayv2_integration" "lambda_integration" {
  api_id           = aws_apigatewayv2_api.http_api.id
  integration_type = "AWS_PROXY"
  integration_uri  = aws_lambda_function.file_uploader.invoke_arn
}

resource "aws_apigatewayv2_route" "upload_route" {
  api_id    = aws_apigatewayv2_api.http_api.id
  route_key = "POST /upload"
  target    = "integrations/${aws_apigatewayv2_integration.lambda_integration.id}"
}

# Give API Gateway permission to invoke our Lambda function
resource "aws_lambda_permission" "api_gateway_invoke" {
  statement_id  = "AllowAPIGatewayInvoke"
  action        = "lambda:InvokeFunction"
  function_name = aws_lambda_function.file_uploader.function_name
  principal     = "apigateway.amazonaws.com"
  source_arn    = "${aws_apigatewayv2_api.http_api.execution_arn}/*/*"
}