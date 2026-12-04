resource "aws_security_group" "probe" {
  name        = "${local.name}-probe-sg"
  description = "No inbound access; HTTPS and lab HTTP outbound"
  vpc_id      = local.network.vpc_id
}

resource "aws_vpc_security_group_egress_rule" "probe_https" {
  security_group_id = aws_security_group.probe.id
  cidr_ipv4         = "0.0.0.0/0"
  ip_protocol       = "tcp"
  from_port         = 443
  to_port           = 443
}

resource "aws_security_group" "fault" {
  count       = local.is_dev ? 1 : 0
  name        = "${local.name}-fault-sg"
  description = "Disposable HTTP target"
  vpc_id      = local.network.vpc_id
}

resource "aws_vpc_security_group_egress_rule" "probe_http" {
  count                        = local.is_dev ? 1 : 0
  security_group_id            = aws_security_group.probe.id
  referenced_security_group_id = aws_security_group.fault[0].id
  ip_protocol                  = "tcp"
  from_port                    = 8080
  to_port                      = 8080
}

resource "aws_vpc_security_group_ingress_rule" "fault_http" {
  count                        = local.is_dev && var.fault_mode != "sg" ? 1 : 0
  security_group_id            = aws_security_group.fault[0].id
  referenced_security_group_id = aws_security_group.probe.id
  ip_protocol                  = "tcp"
  from_port                    = 8080
  to_port                      = 8080
}

resource "aws_vpc_security_group_egress_rule" "fault_https" {
  count             = local.is_dev ? 1 : 0
  security_group_id = aws_security_group.fault[0].id
  cidr_ipv4         = "0.0.0.0/0"
  ip_protocol       = "tcp"
  from_port         = 443
  to_port           = 443
}
