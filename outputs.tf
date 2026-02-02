output "bucket_name" {
  description = "Name of the S3 bucket storing images"
  value       = aws_s3_bucket.images.id
}

output "bucket_arn" {
  description = "ARN of the S3 bucket"
  value       = aws_s3_bucket.images.arn
}

output "table_name" {
  description = "Name of the DynamoDB table"
  value       = aws_dynamodb_table.images_metadata.id
}

output "table_arn" {
  description = "ARN of the DynamoDB table"
  value       = aws_dynamodb_table.images_metadata.arn
}

output "s3_trigger_lambda_name" {
  description = "Name of the S3 trigger Lambda function"
  value       = aws_lambda_function.s3_trigger.function_name
}

output "s3_trigger_lambda_arn" {
  description = "ARN of the S3 trigger Lambda function"
  value       = aws_lambda_function.s3_trigger.arn
}

output "api_handler_lambda_name" {
  description = "Name of the API handler Lambda function"
  value       = aws_lambda_function.api_handler.function_name
}

output "api_handler_lambda_arn" {
  description = "ARN of the API handler Lambda function"
  value       = aws_lambda_function.api_handler.arn
}

output "api_id" {
  description = "ID of the API Gateway"
  value       = aws_api_gateway_rest_api.main.id
}

output "api_url" {
  description = "Base URL of the API Gateway"
  value       = aws_api_gateway_stage.prod.invoke_url
}

output "api_endpoint" {
  description = "Full API endpoint URL for latest picture"
  value       = "${aws_api_gateway_stage.prod.invoke_url}/latest-picture"
}

output "lambda_execution_role_arn" {
  description = "ARN of the Lambda execution role"
  value       = aws_iam_role.lambda_execution_role.arn
}
