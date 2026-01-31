output "api_gateway_url" {
  description = "The URL of the API Gateway"
  value       = google_api_gateway_gateway.gateway.default_hostname
}

output "api_key_secret_name" {
  description = "The name of the Secret Manager secret containing the API Key"
  value       = google_secret_manager_secret.api_key_secret.name
}
