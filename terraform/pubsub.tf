resource "google_pubsub_topic" "requests" {
  name = "image-processing-requests"
}

resource "google_pubsub_topic" "results" {
  name = "image-processing-results"
}
