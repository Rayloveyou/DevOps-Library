resource "google_storage_bucket" "bucket" {
  name     = "${var.common.env}-${var.common.project}-${var.name}-bucket"
  location = var.location
  cors {
    origin = ["*"]
    method = ["GET", "HEAD", "PUT", "POST", "DELETE", "OPTIONS"]
    response_header = [
      "Content-Type",
      "Authorization",
      "Access-Control-Allow-Origin",
      "X-Upload-Content-Length",
      "X-Goog-Resumable",
      "x-goog-content-length-range"
    ]
    max_age_seconds = 3600
  }
}

resource "google_storage_bucket_access_control" "public_rule" {
  count = var.public_bucket ? 1 : 0
  bucket = google_storage_bucket.bucket.name
  role   = "READER"
  entity = "allUsers"
}

output "bucket_id" {
  value = google_storage_bucket.bucket.id
}
output "bucket_name" {
  value = google_storage_bucket.bucket.name
}
output "bucket_url" {
  value = google_storage_bucket.bucket.url
}
