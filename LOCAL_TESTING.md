# Local Testing Guide

If you cannot deploy to Google Cloud due to billing restrictions, you can verify your code runs locally using the `functions-framework`.

## Prerequisites

-   Python 3.10+ installed
-   `pip` installed

## Setup

1.  **Create a virtual environment**:
    ```bash
    python -m venv venv
    .\venv\Scripts\activate
    ```

2.  **Install dependencies**:
    ```bash
    pip install functions-framework google-cloud-storage google-cloud-pubsub Pillow
    ```

## Running Functions

You can run each function on a different port.

### 1. Upload Function (HTTP)

```bash
functions-framework --target=upload_image --source=functions/upload-image/main.py --port=8080
```
*   **Test**: Send a POST request to `http://localhost:8080` (Note: This will fail to *upload* to GCS without valid credentials/internet, but verifies the function starts).

### 2. Process Image Function (Event-Driven)

```bash
functions-framework --target=process_image --source=functions/process-image/main.py --port=8081 --signature-type=cloudevent
```
*   **Test**: Send a CloudEvent POST request to assertions.

### 3. Log Notification Function (Event-Driven)

```bash
functions-framework --target=log_notification --source=functions/log-notification/main.py --port=8082 --signature-type=cloudevent
```

## Note on Cloud Services
Since your code depends on **real** Cloud Storage and Pub/Sub services (even when running locally), you would still need GCP credentials (`gcloud auth application-default login`) and a valid project with those API enabled for the code to fully succeed. 

However, running the commands above will at least prove your **Python syntax is correct** and the functions **can start up**.
