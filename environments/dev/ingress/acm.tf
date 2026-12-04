resource "aws_acm_certificate" "application" {
  count = local.https_enabled ? 1 : 0

  domain_name       = var.domain_name
  validation_method = "DNS"

  lifecycle {
    create_before_destroy = true
  }

  tags = {
    Name = "${local.name_prefix}-certificate"
  }
}

resource "aws_route53_record" "certificate_validation" {
  count = local.https_enabled ? 1 : 0

  zone_id = var.hosted_zone_id

  name = one(
    aws_acm_certificate.application[0].domain_validation_options
  ).resource_record_name

  type = one(
    aws_acm_certificate.application[0].domain_validation_options
  ).resource_record_type

  records = [
    one(
      aws_acm_certificate.application[0].domain_validation_options
    ).resource_record_value
  ]

  ttl = 60
}

resource "aws_acm_certificate_validation" "application" {
  count = local.https_enabled ? 1 : 0

  certificate_arn = aws_acm_certificate.application[0].arn

  validation_record_fqdns = [
    aws_route53_record.certificate_validation[0].fqdn
  ]
}