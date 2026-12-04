output "result" {
  value = {
    environment        = var.environment
    fault_mode         = var.fault_mode
    region             = "us-east-1"
    vpc_id             = local.network.vpc_id
    vpc_cidr           = local.network.vpc_cidr
    public_subnet_ids  = local.network.public_subnet_ids
    private_subnet_ids = local.network.private_subnet_ids
    database_subnet_ids = local.network.database_subnet_ids
    isolated_route_table_ids = local.network.isolated_route_table_ids
    private_route_table_ids  = local.network.private_route_table_ids
    public_route_table_id    = local.network.public_route_table_id
    internet_gateway_id      = local.network.internet_gateway_id
    nat_gateway_ids          = local.network.nat_gateway_ids
    nat_public_ips           = local.network.nat_public_ips
    nat_for_az               = local.nat_for_az
    s3_endpoint_id           = local.network.s3_endpoint_id
    flow_log_group_name       = local.network.flow_log_group_name
    bucket                   = aws_s3_bucket.test.id
    test_text                = local.test_text
    role_name                = aws_iam_role.probe.name
    probes = {
      for key, instance in aws_instance.probe : key => {
        id  = instance.id
        eni = instance.primary_network_interface_id
      }
    }
    fault = local.is_dev ? {
      id       = aws_instance.fault[0].id
      eni      = aws_instance.fault[0].primary_network_interface_id
      ip       = aws_instance.fault[0].private_ip
      subnet   = aws_subnet.fault[0].id
      rt       = aws_route_table.fault[0].id
      acl      = aws_network_acl.fault[0].id
      sg       = aws_security_group.fault[0].id
    } : null
  }
}
