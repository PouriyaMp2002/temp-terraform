data "aws_lb" "application" {
  count = var.publish_dns ? 1 : 0

  name = local.alb_name
}

resource "aws_route53_record" "application" {
  count = var.publish_dns ? 1 : 0

  zone_id = var.hosted_zone_id
  name    = var.domain_name
  type    = "A"

  alias {
    name                   = data.aws_lb.application[0].dns_name
    zone_id                = data.aws_lb.application[0].zone_id
    evaluate_target_health = true
  }
}