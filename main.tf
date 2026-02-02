# ========================================
# S3 Bucket for storing space images
# ========================================
resource "aws_s3_bucket" "images" {
  bucket = var.bucket_name

  tags = {
    Name        = var.bucket_name
    Project     = var.project_name
    Environment = var.environment
  }
}

# Block public access to the bucket
resource "aws_s3_bucket_public_access_block" "images" {
  bucket = aws_s3_bucket.images.id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

# ========================================
# DynamoDB Table for image metadata
# ========================================
resource "aws_dynamodb_table" "images_metadata" {
  name           = var.table_name
  billing_mode   = "PAY_PER_REQUEST"
  hash_key       = "ImageID"

  attribute {
    name = "ImageID"
    type = "S"
  }

  attribute {
    name = "Timestamp"
    type = "N"
  }

  # Global Secondary Index to query by timestamp
  global_secondary_index {
    name            = "TimestampIndex"
    hash_key        = "Timestamp"
    projection_type = "ALL"
  }

  tags = {
    Name        = var.table_name
    Project     = var.project_name
    Environment = var.environment
  }
}

# ========================================
# IAM Role for Lambda Functions
# ========================================
resource "aws_iam_role" "lambda_execution_role" {
  name = "${var.project_name}-lambda-execution-role"

  # Trust policy allowing Lambda to assume this role
  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = "sts:AssumeRole"
        Effect = "Allow"
        Principal = {
          Service = "lambda.amazonaws.com"
        }
      }
    ]
  })

  tags = {
    Name    = "${var.project_name}-lambda-execution-role"
    Project = var.project_name
  }
}

# IAM Policy for Lambda functions with least privilege
resource "aws_iam_policy" "lambda_policy" {
  name        = "${var.project_name}-lambda-policy"
  description = "Policy for Stardust Lambda functions to access S3 and DynamoDB"

  # Define specific permissions needed
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        # Allow reading from S3 bucket
        Effect = "Allow"
        Action = [
          "s3:GetObject",
          "s3:ListBucket"
        ]
        Resource = [
          aws_s3_bucket.images.arn,
          "${aws_s3_bucket.images.arn}/*"
        ]
      },
      {
        # Allow writing to DynamoDB
        Effect = "Allow"
        Action = [
          "dynamodb:PutItem",
          "dynamodb:GetItem",
          "dynamodb:Scan",
          "dynamodb:Query"
        ]
        Resource = [
          aws_dynamodb_table.images_metadata.arn,
          "${aws_dynamodb_table.images_metadata.arn}/index/*"
        ]
      },
      {
        # Allow writing logs to CloudWatch
        Effect = "Allow"
        Action = [
          "logs:CreateLogGroup",
          "logs:CreateLogStream",
          "logs:PutLogEvents"
        ]
        Resource = "arn:aws:logs:*:*:*"
      }
    ]
  })
}

# Attach the policy to the role
resource "aws_iam_role_policy_attachment" "lambda_policy_attachment" {
  role       = aws_iam_role.lambda_execution_role.name
  policy_arn = aws_iam_policy.lambda_policy.arn
}

# ========================================
# Lambda Function 1: S3 Trigger
# ========================================

# Package the S3 trigger Lambda code
data "archive_file" "s3_trigger_lambda" {
  type        = "zip"
  source_dir  = "${path.module}/lambda_code/s3_trigger"
  output_path = "${path.module}/lambda_code/s3_trigger.zip"
}

resource "aws_lambda_function" "s3_trigger" {
  filename         = data.archive_file.s3_trigger_lambda.output_path
  function_name    = var.s3_trigger_lambda_name
  role            = aws_iam_role.lambda_execution_role.arn
  handler         = "main.lambda_handler"
  source_code_hash = data.archive_file.s3_trigger_lambda.output_base64sha256
  runtime         = var.lambda_runtime
  timeout         = var.lambda_timeout
  memory_size     = var.lambda_memory_size

  environment {
    variables = {
      TABLE_NAME  = var.table_name
      BUCKET_NAME = var.bucket_name
    }
  }

  tags = {
    Name    = var.s3_trigger_lambda_name
    Project = var.project_name
  }
}

# Grant S3 permission to invoke the Lambda
resource "aws_lambda_permission" "allow_s3" {
  statement_id  = "AllowExecutionFromS3"
  action        = "lambda:InvokeFunction"
  function_name = aws_lambda_function.s3_trigger.function_name
  principal     = "s3.amazonaws.com"
  source_arn    = aws_s3_bucket.images.arn
}

# Configure S3 bucket to trigger Lambda on object creation
resource "aws_s3_bucket_notification" "bucket_notification" {
  bucket = aws_s3_bucket.images.id

  lambda_function {
    lambda_function_arn = aws_lambda_function.s3_trigger.arn
    events              = ["s3:ObjectCreated:*"]
    filter_suffix       = ".jpg"
  }

  lambda_function {
    lambda_function_arn = aws_lambda_function.s3_trigger.arn
    events              = ["s3:ObjectCreated:*"]
    filter_suffix       = ".png"
  }

  depends_on = [aws_lambda_permission.allow_s3]
}

# ========================================
# Lambda Function 2: API Handler
# ========================================

# Package the API handler Lambda code
data "archive_file" "api_handler_lambda" {
  type        = "zip"
  source_dir  = "${path.module}/lambda_code/api_handler"
  output_path = "${path.module}/lambda_code/api_handler.zip"
}

resource "aws_lambda_function" "api_handler" {
  filename         = data.archive_file.api_handler_lambda.output_path
  function_name    = var.api_handler_lambda_name
  role            = aws_iam_role.lambda_execution_role.arn
  handler         = "main.lambda_handler"
  source_code_hash = data.archive_file.api_handler_lambda.output_base64sha256
  runtime         = var.lambda_runtime
  timeout         = var.lambda_timeout
  memory_size     = var.lambda_memory_size

  environment {
    variables = {
      TABLE_NAME = var.table_name
    }
  }

  tags = {
    Name    = var.api_handler_lambda_name
    Project = var.project_name
  }
}

# ========================================
# API Gateway REST API (v1 - Compatible with LocalStack Free)
# ========================================

resource "aws_api_gateway_rest_api" "main" {
  name        = var.api_name
  description = "API for fetching latest space picture metadata"

  endpoint_configuration {
    types = ["REGIONAL"]
  }

  tags = {
    Name    = var.api_name
    Project = var.project_name
  }
}

# Create /latest-picture resource
resource "aws_api_gateway_resource" "latest_picture" {
  rest_api_id = aws_api_gateway_rest_api.main.id
  parent_id   = aws_api_gateway_rest_api.main.root_resource_id
  path_part   = "latest-picture"
}

# Create GET method
resource "aws_api_gateway_method" "get_latest_picture" {
  rest_api_id   = aws_api_gateway_rest_api.main.id
  resource_id   = aws_api_gateway_resource.latest_picture.id
  http_method   = "GET"
  authorization = "NONE"
}

# Integrate with Lambda
resource "aws_api_gateway_integration" "lambda_integration" {
  rest_api_id             = aws_api_gateway_rest_api.main.id
  resource_id             = aws_api_gateway_resource.latest_picture.id
  http_method             = aws_api_gateway_method.get_latest_picture.http_method
  integration_http_method = "POST"
  type                    = "AWS_PROXY"
  uri                     = aws_lambda_function.api_handler.invoke_arn
}

# Deploy the API
resource "aws_api_gateway_deployment" "main" {
  rest_api_id = aws_api_gateway_rest_api.main.id

  triggers = {
    redeployment = sha1(jsonencode([
      aws_api_gateway_resource.latest_picture.id,
      aws_api_gateway_method.get_latest_picture.id,
      aws_api_gateway_integration.lambda_integration.id,
    ]))
  }

  lifecycle {
    create_before_destroy = true
  }

  depends_on = [
    aws_api_gateway_integration.lambda_integration
  ]
}

# Create stage
resource "aws_api_gateway_stage" "prod" {
  deployment_id = aws_api_gateway_deployment.main.id
  rest_api_id   = aws_api_gateway_rest_api.main.id
  stage_name    = "prod"

  tags = {
    Name    = "${var.api_name}-prod-stage"
    Project = var.project_name
  }
}

# Grant API Gateway permission to invoke Lambda
resource "aws_lambda_permission" "api_gateway" {
  statement_id  = "AllowExecutionFromAPIGateway"
  action        = "lambda:InvokeFunction"
  function_name = aws_lambda_function.api_handler.function_name
  principal     = "apigateway.amazonaws.com"
  source_arn    = "${aws_api_gateway_rest_api.main.execution_arn}/*/*"
}