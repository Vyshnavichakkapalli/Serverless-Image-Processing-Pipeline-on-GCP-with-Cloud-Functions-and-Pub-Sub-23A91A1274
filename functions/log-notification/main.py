import functions_framework
import base64
import json
import logging

# Configure Cloud Logging (standard 'print' also works in Cloud Functions, but logging is better)
# For structured logging, we can print a JSON string or use google-cloud-logging library.
# The requirements say "write a structured log entry to Cloud Logging".
# Simple printing of JSON is often sufficient.
import sys

@functions_framework.cloud_event
def log_notification(cloud_event):
    """Pub/Sub triggered function to log completion."""
    try:
        data = cloud_event.data['message']['data']
        decoded_data = base64.b64decode(data).decode('utf-8')
        message_data = json.loads(decoded_data)
        
        # Create structured log entry
        log_entry = {
            "severity": "INFO",
            "message": "Image processing completed successfully",
            "component": "image-processing-pipeline",
            "details": message_data
        }
        
        # Determine how to output.
        # Direct print of JSON string is interpreted by Cloud Logging as structured log if structured logging is enabled/supported.
        # Alternatively, use google-cloud-logging for explicit structured logging.
        # I'll use simple print(json.dumps(...)) which is the standard way to do structured logging in Cloud Run/Functions environments nicely.
        
        print(json.dumps(log_entry))
        
    except Exception as e:
        print(json.dumps({
            "severity": "ERROR",
            "message": f"Error parsing completion message: {e}"
        }))
