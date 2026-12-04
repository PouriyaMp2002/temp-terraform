locals {
  listener_ports = local.https_enabled ? [80, 443] : [80]

  listener_rules = {
    for pair in setproduct(
      var.allowed_ingress_cidrs,
      local.listener_ports
      ) : "${pair[0]}-${pair[1]}" => {
      cidr = pair[0]
      port = pair[1]
    }
  }

  application_targets = {
    frontend = {
      security_group_id = local.platform.cluster_security_group_id
      port              = 80
    }

    backend_node = {
      security_group_id = local.platform.cluster_security_group_id
      port              = 8080
    }

    backend_pod = {
      security_group_id = local.security.backend_security_group_id
      port              = 8080
    }
  }
}

resource "aws_security_group" "alb" {
  name        = "${local.name_prefix}-alb-sg"
  description = "Application Load Balancer security group"

  vpc_id = local.network.vpc_id

  tags = {
    Name      = "${local.name_prefix}-alb-sg"
    Component = "ingress"
  }
}

resource "aws_vpc_security_group_ingress_rule" "alb_listener" {
  for_each = local.listener_rules

  security_group_id = aws_security_group.alb.id

  description = "Allow approved client traffic"

  cidr_ipv4   = each.value.cidr
  ip_protocol = "tcp"
  from_port   = each.value.port
  to_port     = each.value.port
}

resource "aws_vpc_security_group_egress_rule" "alb_to_application" {
  for_each = local.application_targets

  security_group_id = aws_security_group.alb.id

  referenced_security_group_id = each.value.security_group_id

  description = "Allow ALB traffic to ${each.key}"

  ip_protocol = "tcp"
  from_port   = each.value.port
  to_port     = each.value.port
}

resource "aws_vpc_security_group_ingress_rule" "application_from_alb" {
  for_each = local.application_targets

  security_group_id = each.value.security_group_id

  referenced_security_group_id = aws_security_group.alb.id

  description = "Allow application traffic from ALB"

  ip_protocol = "tcp"
  from_port   = each.value.port
  to_port     = each.value.port
}

resource "aws_vpc_security_group_ingress_rule" "backend_from_kubelet" {
  security_group_id = local.security.backend_security_group_id

  referenced_security_group_id = (
    local.platform.cluster_security_group_id
  )

  description = "Allow kubelet backend health probes"

  ip_protocol = "tcp"
  from_port   = 8080
  to_port     = 8080
}