resource "helm_release" "monitoring" {
  name             = "monitoring"
  namespace        = "monitoring"
  create_namespace = true

  repository = "https://prometheus-community.github.io/helm-charts"

  chart   = "kube-prometheus-stack"
  version = var.prometheus_chart_version

  atomic          = true
  cleanup_on_fail = true
  wait            = true
  timeout         = 900

  values = [
    yamlencode({
      kubeControllerManager = {
        enabled = false
      }

      kubeScheduler = {
        enabled = false
      }

      kubeEtcd = {
        enabled = false
      }

      kubeProxy = {
        enabled = false
      }

      prometheus = {
        enabled = true

        service = {
          type = "ClusterIP"
        }

        prometheusSpec = {
          retention      = var.prometheus_retention
          scrapeInterval = "30s"

          serviceMonitorSelectorNilUsesHelmValues = false
          podMonitorSelectorNilUsesHelmValues     = false
          ruleSelectorNilUsesHelmValues           = false

          resources = {
            requests = {
              cpu    = "200m"
              memory = "512Mi"
            }

            limits = {
              cpu    = "1"
              memory = "1536Mi"
            }
          }

          storageSpec = {
            volumeClaimTemplate = {
              spec = {
                storageClassName = "gp3-encrypted"

                accessModes = [
                  "ReadWriteOnce"
                ]

                resources = {
                  requests = {
                    storage = var.prometheus_storage_size
                  }
                }
              }
            }
          }
        }
      }

      grafana = {
        enabled = true

        service = {
          type = "ClusterIP"
        }

        persistence = {
          enabled          = true
          storageClassName = "gp3-encrypted"
          accessModes      = ["ReadWriteOnce"]
          size             = var.grafana_storage_size
        }

        resources = {
          requests = {
            cpu    = "100m"
            memory = "128Mi"
          }

          limits = {
            cpu    = "500m"
            memory = "512Mi"
          }
        }

        "grafana.ini" = {
          "auth.anonymous" = {
            enabled = false
          }

          users = {
            allow_sign_up = false
          }
        }
      }

      alertmanager = {
        enabled = true

        service = {
          type = "ClusterIP"
        }

        alertmanagerSpec = {
          resources = {
            requests = {
              cpu    = "50m"
              memory = "64Mi"
            }

            limits = {
              cpu    = "200m"
              memory = "256Mi"
            }
          }
        }
      }

      defaultRules = {
        create = true

        rules = {
          etcd                   = false
          kubeControllerManager  = false
          kubeSchedulerAlerting  = false
          kubeSchedulerRecording = false
          kubeProxy              = false
        }
      }
    })
  ]
}

resource "aws_vpc_security_group_ingress_rule" "backend_metrics" {
  security_group_id = local.security.backend_security_group_id

  referenced_security_group_id = (
    local.platform.cluster_security_group_id
  )

  description = "Allow internal Prometheus metrics collection"

  ip_protocol = "tcp"
  from_port   = 9091
  to_port     = 9091
}