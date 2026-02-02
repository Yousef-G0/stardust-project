variable "aws_region" {
  description = "AWS region to deploy resources"
  type        = string
  default     = "us-east-1"
}

variable "project_name" {
  description = "Project name used for resource naming"
  type        = string
  default     = "stardust"
}

variable "environment" {
  description = "Environment name (dev, staging, prod)"
  type        = string
  default     = "dev"
}

variable "bucket_name" {
  description = "Name of the S3 bucket for storing images"
  type        = string
  default     = "stardust-images-bucket"
}

variable "table_name" {
  description = "Name of the DynamoDB table for image metadata"
  type        = string
  default     = "stardust-images-metadata"
}

variable "s3_trigger_lambda_name" {
  description = "Name of the Lambda function triggered by S3 events"
  type        = string
  default     = "stardust-s3-trigger"
}

variable "api_handler_lambda_name" {
  description = "Name of the Lambda function handling API requests"
  type        = string
  default     = "stardust-api-handler"
}

variable "api_name" {
  description = "Name of the API Gateway"
  type        = string
  default     = "stardust-api"
}

variable "lambda_runtime" {
  description = "Runtime for Lambda functions"
  type        = string
  default     = "python3.11"
}

variable "lambda_timeout" {
  description = "Timeout for Lambda functions in seconds"
  type        = number
  default     = 30
}

variable "lambda_memory_size" {
  description = "Memory size for Lambda functions in MB"
  type        = number
  default     = 256
}
