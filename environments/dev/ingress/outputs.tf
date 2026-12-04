output "load_balancer_controller_role_arn" {
  value = aws_iam_role.load_balancer_controller.arn
}

output "load_balancer_controller_version" {
  value = local.controller_version
}

output "alb_name" {
  value = local.alb_name
}

output "alb_security_group_id" {
  value = aws_security_group.alb.id
}

output "certificate_arn" {
  value = local.https_enabled ? (
    aws_acm_certificate_validation.application[0].certificate_arn
  ) : null
}

output "application_domain" {
  value = var.domain_name
}

output "ingress_manifest" {
  description = "Generated Kubernetes Ingress manifest"

  value = yamlencode(local.ingress_manifest)
}