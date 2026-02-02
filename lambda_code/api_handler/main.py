import json
import boto3
import os
from decimal import Decimal

# --- IMPROVED ENDPOINT DETECTION ---
def get_dynamodb_resource():
    # If running inside LocalStack Lambda, LOCALSTACK_HOSTNAME is auto-set
    localstack_hostname = os.environ.get('LOCALSTACK_HOSTNAME')
    
    if localstack_hostname:
        # Use the internal Docker network address
        endpoint_url = f"http://{localstack_hostname}:4566"
    elif os.environ.get('AWS_SAM_LOCAL'):
        # Support for SAM local testing
        endpoint_url = "http://host.docker.internal:4566"
    else:
        # Fallback for real AWS or local execution with AWS_ENDPOINT_URL env var
        endpoint_url = os.environ.get('AWS_ENDPOINT_URL')

    return boto3.resource('dynamodb', endpoint_url=endpoint_url)

# Initialize DynamoDB resource
dynamodb = get_dynamodb_resource()

# Get environment variables
TABLE_NAME = os.environ.get('TABLE_NAME', 'stardust-images-metadata')

class DecimalEncoder(json.JSONEncoder):
    """Helper class to convert DynamoDB Decimal types to JSON"""
    def default(self, obj):
        if isinstance(obj, Decimal):
            return int(obj) if obj % 1 == 0 else float(obj)
        return super(DecimalEncoder, self).default(obj)

def lambda_handler(event, context):
    """
    Lambda function to handle API Gateway requests.
    Returns the latest image metadata from DynamoDB.
    """
    try:
        print(f"Received event: {json.dumps(event, default=str)}")
        
        # Get the DynamoDB table
        table = dynamodb.Table(TABLE_NAME)
        
        # Scan the table to get all items
        response = table.scan()
        items = response.get('Items', [])
        
        if not items:
            return {
                'statusCode': 404,
                'headers': {
                    'Content-Type': 'application/json',
                    'Access-Control-Allow-Origin': '*'
                },
                'body': json.dumps({
                    'message': 'No images found in the database'
                })
            }
        
        # Sort items by timestamp (descending) to get the latest
        sorted_items = sorted(items, key=lambda x: x.get('Timestamp', 0), reverse=True)
        latest_item = sorted_items[0]
        
        print(f"Latest item found: {latest_item.get('ImageID')}")
        
        # Format the response
        response_body = {
            'ImageID': latest_item.get('ImageID'),
            'Title': latest_item.get('Title'),
            'Description': latest_item.get('Description'),
            'S3URL': latest_item.get('S3URL'),
            'Timestamp': latest_item.get('Timestamp'),
            'UploadDate': latest_item.get('UploadDate'),
            'BucketName': latest_item.get('BucketName'),
            'ObjectKey': latest_item.get('ObjectKey')
        }
        
        return {
            'statusCode': 200,
            'headers': {
                'Content-Type': 'application/json',
                'Access-Control-Allow-Origin': '*'
            },
            'body': json.dumps(response_body, cls=DecimalEncoder)
        }
        
    except Exception as e:
        print(f"Error retrieving latest image: {str(e)}")
        import traceback
        traceback.print_exc()
        
        return {
            'statusCode': 500,
            'headers': {
                'Content-Type': 'application/json',
                'Access-Control-Allow-Origin': '*'
            },
            'body': json.dumps({
                'message': 'Error retrieving latest image',
                'error': str(e)
            })
        }