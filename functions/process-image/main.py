import functions_framework
import os
import json
from google.cloud import storage
from google.cloud import pubsub_v1
from PIL import Image, ImageOps
import io

# Environment variables
UPLOAD_BUCKET = os.environ.get('UPLOAD_BUCKET')
PROCESSED_BUCKET = os.environ.get('PROCESSED_BUCKET')
RESULT_TOPIC_ID = os.environ.get('RESULT_TOPIC_ID')
PROJECT_ID = os.environ.get('GCP_PROJECT')

publisher = pubsub_v1.PublisherClient()
storage_client = storage.Client()

@functions_framework.cloud_event
def process_image(cloud_event):
    """Pub/Sub triggered function to process partial images."""
    try:
        data = cloud_event.data['message']['data']
        # data is base64 encoded, but functions framework decodes it automatically if type is right? 
        # Actually cloud_event.data['message']['data'] is usually bytes-like but let's check. 
        # For Pub/Sub CloudEvent, the data field is a base64 encoded string.
        # However, usually the SDK or runtimes handle decoding for 'json' payload if we access it right.
        # Let's decode manually to be safe.
        import base64
        decoded_data = base64.b64decode(data).decode('utf-8')
        event_data = json.loads(decoded_data)
        
        source_bucket_name = event_data['bucket']
        source_blob_name = event_data['name']
        
        print(f"Processing image: {source_bucket_name}/{source_blob_name}")
        
        # Download image
        source_bucket = storage_client.bucket(source_bucket_name)
        source_blob = source_bucket.blob(source_blob_name)
        image_bytes = source_blob.download_as_bytes()
        
        # Process image (Grayscale)
        with Image.open(io.BytesIO(image_bytes)) as img:
            gray_img = ImageOps.grayscale(img)
            
            output_byte_arr = io.BytesIO()
            img_format = img.format if img.format else 'JPEG'
            gray_img.save(output_byte_arr, format=img_format)
            processed_image_bytes = output_byte_arr.getvalue()
        
        # Upload processed image
        processed_bucket = storage_client.bucket(PROCESSED_BUCKET)
        dest_blob_name = f"processed-{source_blob_name}"
        dest_blob = processed_bucket.blob(dest_blob_name)
        dest_blob.upload_from_string(processed_image_bytes, content_type=source_blob.content_type)
        
        print(f"Uploaded processed image to: {PROCESSED_BUCKET}/{dest_blob_name}")
        
        # Publish result message
        topic_path = RESULT_TOPIC_ID
        if not RESULT_TOPIC_ID.startswith('projects'):
            topic_path = publisher.topic_path(PROJECT_ID, RESULT_TOPIC_ID)

        result_message = {
            'original_bucket': source_bucket_name,
            'original_name': source_blob_name,
            'processed_bucket': PROCESSED_BUCKET,
            'processed_name': dest_blob_name,
            'status': 'success'
        }
        
        publisher.publish(topic_path, data=json.dumps(result_message).encode('utf-8')).result()
        print("Published completion message.")

    except Exception as e:
        print(f"Error processing image: {e}")
        # In a real system we might want to NACK or publish to a DLP here
        raise e # Raise to trigger retry if configured
