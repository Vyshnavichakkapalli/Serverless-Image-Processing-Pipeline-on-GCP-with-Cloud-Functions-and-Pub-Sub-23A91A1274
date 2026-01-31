# Serverless Image Processing Pipeline

This project implements a multi-stage, event-driven serverless application on Google Cloud Platform using Terraform.

## Deployment Status: Code Only
**Note:** This project contains the full source code and Infrastructure-as-Code definitions. However, the resources were **not deployed** to a live GCP environment because the user does not have an active Google Cloud Billing Account (required for Cloud Functions 2nd Gen and API Gateway). 

The `submission.json` contains placeholder values. The code can be reviewed and deployed to any billing-enabled GCP project.

## Architecture

1.  **API Gateway**: Fronts the upload function, enforcing API Key security and rate limiting.
2.  **Upload Function (HTTP)**: Receives images, uploads to GCS, and publishes a message to Pub/Sub.
3.  **Process Function (Pub/Sub)**: Triggered by the upload message, converts the image to grayscale, and saves it to a processed bucket.
4.  **Log Notification Function (Pub/Sub)**: Triggered by the processing completion, logs the status to Cloud Logging.

## Prerequisites

-   Google Cloud Platform Account
-   `gcloud` CLI installed and authenticated
-   Terraform installed

## Deployment

1.  **Authenticate**:
    ```bash
    gcloud auth application-default login
    ```

2.  **Initialize Terraform**:
    ```bash
    cd terraform
    terraform init
    ```

3.  **Plan and Apply**:
    Replace `your-project-id` with your actual GCP project ID.
    ```bash
    terraform plan -var="project_id=your-project-id"
    terraform apply -var="project_id=your-project-id"
    ```

4.  **Get Credentials**:
    After deployment, Terraform will output the `api_gateway_url` and `api_key_secret_name`.
    
    You need to retrieve the API Key value from Secret Manager:
    ```bash
    gcloud secrets versions access latest --secret="api-gateway-key"
    ```

5.  **Update `submission.json`**:
    Update the `submission.json` file in the root directory with the Gateway URL and API Key.

    ```json
    {
      "api_url": "https://your-gateway-url-...",
      "api_key": "your-api-key-..."
    }
    ```

## Testing

Upload an image using curl:

```bash
curl -X POST -F "file=@path/to/image.jpg" \
  "https://<GATEWAY_URL>/v1/images/upload?key=<API_KEY>"
```

Check the logs in Cloud Console to verify the pipeline execution.

## Local Execution (Alternative)

If you cannot deploy to Google Cloud, refer to `LOCAL_TESTING.md` for instructions on how to test the functions locally using the Functions Framework.

## Cleanup

To remove all resources:

```bash
terraform destroy -var="project_id=your-project-id"
```
