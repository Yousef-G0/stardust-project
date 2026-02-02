import json
import boto3
import os
from datetime import datetime
import urllib.parse

# --- NEW: INTERNAL NETWORKING LOGIC ---
def get_endpoint():
    # Inside LocalStack container, we use this magic variable
    hostname = os.environ.get('LOCALSTACK_HOSTNAME')
    if hostname:
        return f"http://{hostname}:4566"
    return os.environ.get('AWS_ENDPOINT_URL', 'http://localhost:4566')

endpoint = get_endpoint()

# Initialize AWS clients using the detected endpoint
s3_client = boto3.client('s3', endpoint_url=endpoint)
dynamodb = boto3.resource('dynamodb', endpoint_url=endpoint)

# Get environment variables
TABLE_NAME = os.environ.get('TABLE_NAME', 'stardust-images-metadata')

def lambda_handler(event, context):
    """
    Lambda function triggered when a new image is uploaded to S3.
    Creates a metadata record in DynamoDB.
    """
    try:
        print(f"Received event: {json.dumps(event)}")
        
        # Get the DynamoDB table
        table = dynamodb.Table(TABLE_NAME)
        
        # Process each record in the event
        for record in event.get('Records', []):
            bucket_name = record['s3']['bucket']['name']
            object_key = urllib.parse.unquote_plus(record['s3']['object']['key'])
            
            print(f"Processing file: {object_key} from bucket: {bucket_name}")
            
            # Generate metadata
            image_id = object_key
            timestamp = int(datetime.now().timestamp())
            
            title = os.path.splitext(os.path.basename(object_key))[0]
            title = title.replace('-', ' ').replace('_', ' ').title()
            
            s3_url = f"s3://{bucket_name}/{object_key}"
            description = f"Space image: {title}"
            
            item = {
                'ImageID': image_id,
                'Title': title,
                'Description': description,
                'S3URL': s3_url,
                'Timestamp': timestamp,
                'BucketName': bucket_name,
                'ObjectKey': object_key,
                'UploadDate': datetime.fromtimestamp(timestamp).isoformat()
            }
            
            # Put item in DynamoDB
            response = table.put_item(Item=item)
            
            print(f"Successfully created DynamoDB record for {image_id}")
            print(f"DynamoDB response: {json.dumps(response, default=str)}")
        
        return {
            'statusCode': 200,
            'body': json.dumps({
                'message': 'Successfully processed S3 event',
                'records_processed': len(event.get('Records', []))
            })
        }
        
    except Exception as e:
        print(f"Error processing S3 event: {str(e)}")
        import traceback
        traceback.print_exc()
        
        return {
            'statusCode': 500,
            'body': json.dumps({
                'message': 'Error processing S3 event',
                'error': str(e)
            })
        }