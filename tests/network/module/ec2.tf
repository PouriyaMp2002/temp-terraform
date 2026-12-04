resource "aws_instance" "probe" {
  for_each                    = tomap(local.network.private_subnet_ids)
  ami                         = data.aws_ssm_parameter.al2023.value
  instance_type               = "t3.micro"
  subnet_id                   = each.value
  associate_public_ip_address = false
  vpc_security_group_ids      = [aws_security_group.probe.id]
  iam_instance_profile        = aws_iam_instance_profile.probe.name

  metadata_options {
    http_endpoint = "enabled"
    http_tokens   = "required"
  }
  root_block_device {
    encrypted   = true
    volume_type = "gp3"
    volume_size = 8
  }
  tags = { Name = "${local.name}-app-${each.key}" }
  # Keep the short-lived probes stable if the latest AMI changes mid-test.
  lifecycle {
    ignore_changes = [ami]
  }
  depends_on = [terraform_data.guard, aws_iam_role_policy_attachment.ssm, aws_s3_bucket_policy.test, aws_s3_object.test, aws_vpc_security_group_egress_rule.probe_https]
}

resource "aws_instance" "fault" {
  count                       = local.is_dev ? 1 : 0
  ami                         = data.aws_ssm_parameter.al2023.value
  instance_type               = "t3.micro"
  subnet_id                   = aws_subnet.fault[0].id
  associate_public_ip_address = false
  vpc_security_group_ids      = [aws_security_group.fault[0].id]
  iam_instance_profile        = aws_iam_instance_profile.probe.name
  user_data                   = file("${path.module}/fault-init.sh")

  metadata_options {
    http_endpoint = "enabled"
    http_tokens   = "required"
  }
  root_block_device {
    encrypted   = true
    volume_type = "gp3"
    volume_size = 8
  }
  tags = { Name = "${local.name}-fault" }
  lifecycle {
    ignore_changes = [ami]
  }
  depends_on = [aws_route_table_association.fault, aws_route.fault_nat, aws_network_acl_association.fault, aws_iam_role_policy_attachment.ssm, aws_s3_bucket_policy.test, aws_s3_object.test, aws_vpc_security_group_egress_rule.fault_https]
}
