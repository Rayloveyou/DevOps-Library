data "aws_region" "current" {}

locals {
  mail_from_domain = "${var.mail_from_subdomain}.${var.domain}"
}

# Domain identity for SES
resource "aws_ses_domain_identity" "this" {
  domain = var.domain
}

# DKIM for the domain
resource "aws_ses_domain_dkim" "this" {
  domain = aws_ses_domain_identity.this.domain
}

# DKIM records in Route53 (3 CNAMEs)
resource "aws_route53_record" "dkim" {
  count   = 3
  zone_id = var.zone_id
  name    = format("%s._domainkey.%s", aws_ses_domain_dkim.this.dkim_tokens[count.index], var.domain)
  type    = "CNAME"
  ttl     = var.ttl
  records = [format("%s.dkim.amazonses.com", aws_ses_domain_dkim.this.dkim_tokens[count.index])]
}

# Custom MAIL FROM domain (optional)
resource "aws_ses_domain_mail_from" "this" {
  count = var.enable_mail_from ? 1 : 0

  domain           = aws_ses_domain_identity.this.domain
  mail_from_domain = local.mail_from_domain
}

# SPF for MAIL FROM
resource "aws_route53_record" "spf_mail_from" {
  count = var.enable_mail_from ? 1 : 0

  zone_id = var.zone_id
  name    = aws_ses_domain_mail_from.this[0].mail_from_domain
  type    = "TXT"
  ttl     = var.ttl
  records = ["v=spf1 include:amazonses.com -all"]
}

# MX for MAIL FROM (sending)
resource "aws_route53_record" "mx_mail_from" {
  count = var.enable_mail_from ? 1 : 0

  zone_id = var.zone_id
  name    = aws_ses_domain_mail_from.this[0].mail_from_domain
  type    = "MX"
  ttl     = var.ttl
  records = [format("10 feedback-smtp.%s.amazonses.com", data.aws_region.current.name)]
}
