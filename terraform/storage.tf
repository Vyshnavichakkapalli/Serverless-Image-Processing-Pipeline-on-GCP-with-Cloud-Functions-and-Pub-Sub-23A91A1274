resource "random_id" "bucket_suffix" {
  byte_length = 4
}

resource "google_storage_bucket" "uploads" {
  name          = "${var.project_id}-uploads-${random_id.bucket_suffix.hex}"
  location      = var.region
  force_destroy = var.bucket_force_destroy
  uniform_bucket_level_access = true

  lifecycle_rule {
    condition {
      age = 7
    }
    action {
      type = "Delete"
    }
  }
}

resource "google_storage_bucket" "processed" {
  name          = "${var.project_id}-processed-${random_id.bucket_suffix.hex}"
  location      = var.region
  force_destroy = var.bucket_force_destroy
  uniform_bucket_level_access = true
}
