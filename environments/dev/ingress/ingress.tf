locals {
  ingress_annotations = merge(
    {
      "alb.ingress.kubernetes.io/scheme" = "internet-facing"

      "alb.ingress.kubernetes.io/target-type" = "ip"

      "alb.ingress.kubernetes.io/load-balancer-name" = (
        local.alb_name
      )

      "alb.ingress.kubernetes.io/subnets" = join(
        ",",
        values(local.network.public_subnet_ids)
      )

      "alb.ingress.kubernetes.io/security-groups" = (
        aws_security_group.alb.id
      )

      "alb.ingress.kubernetes.io/manage-backend-security-group-rules" = "false"

      "alb.ingress.kubernetes.io/backend-protocol" = "HTTP"

      "alb.ingress.kubernetes.io/healthcheck-protocol" = "HTTP"

      "alb.ingress.kubernetes.io/healthcheck-path" = "/"

      "alb.ingress.kubernetes.io/healthcheck-port" = "traffic-port"

      "alb.ingress.kubernetes.io/success-codes" = "200"

      "alb.ingress.kubernetes.io/tags" = join(",", [
        "Project=${var.project_name}",
        "Environment=${var.environment}",
        "Component=ingress"
      ])

      "alb.ingress.kubernetes.io/listen-ports" = (
        local.https_enabled
        ? jsonencode([{ HTTP = 80 }, { HTTPS = 443 }])
        : jsonencode([{ HTTP = 80 }])
      )
    },

    local.https_enabled ? {
      "alb.ingress.kubernetes.io/certificate-arn" = (
        aws_acm_certificate_validation.application[0].certificate_arn
      )

      "alb.ingress.kubernetes.io/ssl-redirect" = "443"

      "alb.ingress.kubernetes.io/ssl-policy" = (
        "ELBSecurityPolicy-TLS13-1-2-2021-06"
      )
    } : {}
  )

  ingress_manifest = {
    apiVersion = "networking.k8s.io/v1"
    kind       = "Ingress"

    metadata = {
      name        = "platform-ingress"
      namespace   = "application"
      annotations = local.ingress_annotations
    }

    spec = {
      ingressClassName = "alb"

      rules = [
        merge(
          local.https_enabled ? {
            host = var.domain_name
          } : {},
          {
            http = {
              paths = [
                {
                  path     = "/api"
                  pathType = "Prefix"

                  backend = {
                    service = {
                      name = "backend"
                      port = {
                        number = 8080
                      }
                    }
                  }
                },
                {
                  path     = "/"
                  pathType = "Prefix"

                  backend = {
                    service = {
                      name = "frontend"
                      port = {
                        number = 80
                      }
                    }
                  }
                }
              ]
            }
          }
        )
      ]
    }
  }
}