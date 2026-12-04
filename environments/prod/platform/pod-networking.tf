resource "aws_vpc_security_group_egress_rule" "backend_dns" {
  for_each = toset(["tcp", "udp"])

  security_group_id = (
    data.terraform_remote_state.security.outputs.backend_security_group_id
  )

  referenced_security_group_id = (
    module.eks.cluster_security_group_id
  )

  description = "Allow backend DNS resolution"

  ip_protocol = each.key
  from_port   = 53
  to_port     = 53
}

resource "aws_vpc_security_group_ingress_rule" "coredns_from_backend" {
  for_each = toset(["tcp", "udp"])

  security_group_id = (
    module.eks.cluster_security_group_id
  )

  referenced_security_group_id = (
    data.terraform_remote_state.security.outputs.backend_security_group_id
  )

  description = "Allow DNS requests from backend pods"

  ip_protocol = each.key
  from_port   = 53
  to_port     = 53
}

resource "aws_vpc_security_group_egress_rule" "backend_https" {
  security_group_id = (
    data.terraform_remote_state.security.outputs.backend_security_group_id
  )

  description = "Allow HTTPS connections to AWS services"

  ip_protocol = "tcp"
  from_port   = 443
  to_port     = 443

  cidr_ipv4 = "0.0.0.0/0"
}