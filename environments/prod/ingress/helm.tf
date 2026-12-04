resource "helm_release" "load_balancer_controller" {
  name       = "aws-load-balancer-controller"
  namespace  = "kube-system"
  repository = "https://aws.github.io/eks-charts"

  chart   = "aws-load-balancer-controller"
  version = local.controller_version

  atomic          = true
  cleanup_on_fail = true
  wait            = true
  timeout         = 600

  values = [
    yamlencode({
      clusterName = local.platform.cluster_name

      region = var.aws_region
      vpcId  = local.network.vpc_id

      replicaCount = 2

      serviceAccount = {
        create = true
        name   = local.controller_service_account
      }

      ingressClass = "alb"

      createIngressClassResource = true

      ingressClassConfig = {
        default = false
      }

      enableServiceMutatorWebhook = false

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
    })
  ]

  depends_on = [
    aws_eks_pod_identity_association.load_balancer_controller
  ]
}