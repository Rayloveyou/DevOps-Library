output "cloudfront_frontend_distribution_id" {
  description = "ID of the CloudFront frontend distribution."
  value       = aws_cloudfront_distribution.distribution.id
}

output "cloudfront_frontend_domain_name" {
  description = "Domain name of the CloudFront frontend distribution."
  value       = aws_cloudfront_distribution.distribution.domain_name
}

output "cloudfront_cert_arn" {
  description = "Cloudfront cert arn"
  value       = aws_acm_certificate.cloudfront_cert.arn
}