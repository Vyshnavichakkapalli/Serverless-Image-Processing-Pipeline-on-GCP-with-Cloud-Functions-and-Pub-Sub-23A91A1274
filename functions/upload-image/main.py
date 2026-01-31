import functions_framework
import os
import json
from google.cloud import storage
from google.cloud import pubsub_v1
import uuid

# Environment variables
UPLOAD_BUCKET = os.environ.get('UPLOAD_BUCKET')
TOPIC_ID = os.environ.get('TOPIC_ID')
PROJECT_ID = os.environ.get('GCP_PROJECT') # Automatically set in Cloud Functions

publisher = pubsub_v1.PublisherClient()
storage_client = storage.Client()

@functions_framework.http
def upload_image(request):
    """HTTP Cloud Function to upload an image and publish a message."""
    
    # Handle CORS/Preflight requests if needed (though API Gateway handles some of this)
    if request.method == 'OPTIONS':
        headers = {
            'Access-Control-Allow-Origin': '*',
            'Access-Control-Allow-Methods': 'POST',
            'Access-Control-Allow-Headers': 'Content-Type',
            'Access-Control-Max-Age': '3600'
        }
        return ('', 204, headers)

    if request.method != 'POST':
        return ('Method not allowed', 405)

    headers = {
        'Access-Control-Allow-Origin': '*'
    }

    # API Gateway validates API Key, but we should ensure there is a file
    if 'file' not in request.files:
        return ('No file provided', 400, headers)

    file = request.files['file']
    if file.filename == '':
        return ('No file selected', 400, headers)

    # Generate a unique filename to prevent collisions
    file_extension = os.path.splitext(file.filename)[1]
    unique_filename = f"{uuid.uuid4()}{file_extension}"
    
    try:
        # Upload to GCS
        bucket = storage_client.bucket(UPLOAD_BUCKET)
        blob = bucket.blob(unique_filename)
        blob.upload_from_file(file.stream, content_type=file.content_type)
        
        # Publish to Pub/Sub
        topic_path = TOPIC_ID # Could be full path projects/.../topics/... or just ID if using same project
        # Ensure topic_path is fully qualified if just ID passed
        if not TOPIC_ID.startswith('projects'):
            topic_path = publisher.topic_path(PROJECT_ID, TOPIC_ID)
        else:
            topic_path = TOPIC_ID

        message_json = json.dumps({
            'bucket': UPLOAD_BUCKET,
            'name': unique_filename,
            'original_name': file.filename
        })
        message_bytes = message_json.encode('utf-8')
        
        publish_future = publisher.publish(topic_path, data=message_bytes)
        publish_future.result() # Wait for publish to succeed

        return (json.dumps({'id': unique_filename, 'status': 'accepted'}), 202, headers)

    except Exception as e:
        print(f"Error: {e}")
        return (f"Internal Server Error: {e}", 500, headers)
