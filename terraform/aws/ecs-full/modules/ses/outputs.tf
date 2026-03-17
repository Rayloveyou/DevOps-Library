output "domain_identity_arn" {
  description = "SES domain identity ARN"
  value       = aws_ses_domain_identity.this.arn
}

output "dkim_tokens" {
  description = "DKIM tokens for the domain"
  value       = aws_ses_domain_dkim.this.dkim_tokens
}

output "dkim_records" {
  description = "DKIM CNAME records to publish"
  value = [
    for r in aws_route53_record.dkim : {
      name  = r.name
      type  = r.type
      value = join("", r.records)
      ttl   = r.ttl
    }
  ]
}

output "mail_from_domain" {
  description = "Custom MAIL FROM domain (if enabled)"
  value       = try(aws_ses_domain_mail_from.this[0].mail_from_domain, null)
}

output "mail_from_spf_record" {
  description = "SPF TXT record for MAIL FROM domain"
  value       = try(aws_route53_record.spf_mail_from[0].fqdn, null)
}

output "mail_from_mx_record" {
  description = "MX record for MAIL FROM domain"
  value       = try(aws_route53_record.mx_mail_from[0].fqdn, null)
}
