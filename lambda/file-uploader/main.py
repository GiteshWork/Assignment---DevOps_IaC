import os
import base64
import boto3
import json
from datetime import datetime

# Get the S3 bucket name from the environment variables
S3_BUCKET_NAME = os.environ.get('S3_BUCKET_NAME')

# Initialize the S3 client
s3_client = boto3.client('s3')

def handler(event, context):
    """
    This function receives a file upload from API Gateway,
    decodes it, and uploads it to an S3 bucket.
    """
    try:
        # The file content is in the 'body' of the event, base64 encoded
        file_content = base64.b64decode(event['body'])
        
        # Get the file name from the headers, or create a default one
        headers = event.get('headers', {})
        file_name = headers.get('x-file-name', f"upload-{datetime.utcnow().isoformat()}.bin")

        print(f"Received file '{file_name}' to be uploaded to bucket '{S3_BUCKET_NAME}'")

        # Upload the file to S3
        s3_client.put_object(
            Bucket=S3_BUCKET_NAME,
            Key=file_name,
            Body=file_content
        )

        print("Successfully uploaded to S3")
        
        # Return a success response
        return {
            'statusCode': 200,
            'body': json.dumps({
                'message': 'File uploaded successfully!',
                'bucket': S3_BUCKET_NAME,
                'fileName': file_name
            })
        }

    except Exception as e:
        print(f"Error: {e}")
        # Return an error response
        return {
            'statusCode': 500,
            'body': json.dumps({
                'message': 'Internal Server Error',
                'error': str(e)
            })
        }