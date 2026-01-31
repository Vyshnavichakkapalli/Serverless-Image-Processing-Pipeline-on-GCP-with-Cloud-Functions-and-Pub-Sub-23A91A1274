resource "google_api_gateway_api" "api" {
  provider = google-beta
  api_id   = "image-api"
}

resource "google_api_gateway_api_config" "config" {
  provider      = google-beta
  api           = google_api_gateway_api.api.api_id
  api_config_id_prefix = "image-api-config-"

  openapi_documents {
    document {
      path     = "spec.yaml"
      contents = base64encode(templatefile("${path.module}/openapi.yaml", {
        upload_function_url = google_cloudfunctions2_function.upload_image.service_config[0].uri
      }))
    }
  }

  gateway_config {
    backend_config {
      google_service_account = google_service_account.functions_sa.email
    }
  }

  lifecycle {
    create_before_destroy = true
  }
}

resource "google_api_gateway_gateway" "gateway" {
  provider   = google-beta
  api_config = google_api_gateway_api_config.config.id
  gateway_id = "image-gateway"
  region     = var.region
}

# API Key
resource "google_apikeys_key" "api_key" {
  name         = "image-api-key"
  display_name = "Image API Key"

  restrictions {
    api_targets {
      service = "apigateway.googleapis.com"
    }
  }
}

# Store API Key in Secret Manager
resource "google_secret_manager_secret" "api_key_secret" {
  secret_id = "api-gateway-key"
  replication {
    user_managed {
      replicas {
        location = var.region
      }
    }
  }
}

resource "google_secret_manager_secret_version" "api_key_secret_version" {
  secret = google_secret_manager_secret.api_key_secret.id
  secret_data = google_apikeys_key.api_key.key_string
}
