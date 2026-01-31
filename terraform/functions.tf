# Zip the function source codes
data "archive_file" "upload_image_zip" {
  type        = "zip"
  source_dir  = "${path.module}/../functions/upload-image"
  output_path = "${path.module}/../functions/upload-image.zip"
}

data "archive_file" "process_image_zip" {
  type        = "zip"
  source_dir  = "${path.module}/../functions/process-image"
  output_path = "${path.module}/../functions/process-image.zip"
}

data "archive_file" "log_notification_zip" {
  type        = "zip"
  source_dir  = "${path.module}/../functions/log-notification"
  output_path = "${path.module}/../functions/log-notification.zip"
}

# Upload zips to a bucket for Cloud Functions source
resource "google_storage_bucket_object" "upload_image_zip" {
  name   = "upload-image-${data.archive_file.upload_image_zip.output_md5}.zip"
  bucket = google_storage_bucket.uploads.name # Using uploads bucket for source code to save creating another bucket, or could create a specific source-bucket.
  source = data.archive_file.upload_image_zip.output_path
}

resource "google_storage_bucket_object" "process_image_zip" {
  name   = "process-image-${data.archive_file.process_image_zip.output_md5}.zip"
  bucket = google_storage_bucket.uploads.name
  source = data.archive_file.process_image_zip.output_path
}

resource "google_storage_bucket_object" "log_notification_zip" {
  name   = "log-notification-${data.archive_file.log_notification_zip.output_md5}.zip"
  bucket = google_storage_bucket.uploads.name
  source = data.archive_file.log_notification_zip.output_path
}


# Upload Image Function (HTTP)
resource "google_cloudfunctions2_function" "upload_image" {
  name        = "upload-image"
  location    = var.region
  description = "Uploads image to GCS and publishes message"

  build_config {
    runtime     = "python310"
    entry_point = "upload_image" 
    source {
      storage_source {
        bucket = google_storage_bucket.uploads.name
        object = google_storage_bucket_object.upload_image_zip.name
      }
    }
  }

  service_config {
    max_instance_count = 10
    available_memory   = "256M"
    timeout_seconds    = 60
    service_account_email = google_service_account.functions_sa.email
    environment_variables = {
      UPLOAD_BUCKET = google_storage_bucket.uploads.name
      TOPIC_ID      = google_pubsub_topic.requests.id
    }
  }
}

# Process Image Function (Pub/Sub)
resource "google_cloudfunctions2_function" "process_image" {
  name        = "process-image"
  location    = var.region
  description = "Processes image from GCS"

  build_config {
    runtime     = "python310"
    entry_point = "process_image"
    source {
      storage_source {
        bucket = google_storage_bucket.uploads.name
        object = google_storage_bucket_object.process_image_zip.name
      }
    }
  }

  service_config {
    max_instance_count = 10
    available_memory   = "512M"
    timeout_seconds    = 60
    service_account_email = google_service_account.functions_sa.email
    environment_variables = {
      UPLOAD_BUCKET    = google_storage_bucket.uploads.name
      PROCESSED_BUCKET = google_storage_bucket.processed.name
      RESULT_TOPIC_ID  = google_pubsub_topic.results.id
    }
  }

  event_trigger {
    trigger_region = var.region
    event_type     = "google.cloud.pubsub.topic.v1.messagePublished"
    pubsub_topic   = google_pubsub_topic.requests.id
    retry_policy   = "RETRY_POLICY_RETRY"
  }
}

# Log Notification Function (Pub/Sub)
resource "google_cloudfunctions2_function" "log_notification" {
  name        = "log-notification"
  location    = var.region
  description = "Logs completion of processing"

  build_config {
    runtime     = "python310"
    entry_point = "log_notification"
    source {
      storage_source {
        bucket = google_storage_bucket.uploads.name
        object = google_storage_bucket_object.log_notification_zip.name
      }
    }
  }

  service_config {
    max_instance_count = 10
    available_memory   = "256M"
    timeout_seconds    = 60
    service_account_email = google_service_account.functions_sa.email
  }

  event_trigger {
    trigger_region = var.region
    event_type     = "google.cloud.pubsub.topic.v1.messagePublished"
    pubsub_topic   = google_pubsub_topic.results.id
    retry_policy   = "RETRY_POLICY_DO_NOT_RETRY" # Logging doesn't really need retry if it fails
  }
}

# Allow unauthenticated (or authenticated via Gateway) access to the HTTP function
resource "google_cloud_run_service_iam_member" "upload_invoker" {
  project  = google_cloudfunctions2_function.upload_image.project
  location = google_cloudfunctions2_function.upload_image.location
  service  = google_cloudfunctions2_function.upload_image.name

  role   = "roles/run.invoker"
  member = "serviceAccount:${google_service_account.functions_sa.email}" # Gateway uses this SA
}
