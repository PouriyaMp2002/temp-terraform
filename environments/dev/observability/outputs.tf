output "autoscaler_role_arn" {
  value = aws_iam_role.autoscaler.arn
}

output "monitoring_namespace" {
  value = helm_release.monitoring.namespace
}

output "monitoring_release" {
  value = helm_release.monitoring.name
}

output "cloudwatch_dashboard_name" {
  value = aws_cloudwatch_dashboard.platform.dashboard_name
}

output "alert_topic_arn" {
  value = aws_sns_topic.alerts.arn
}

output "cloudwatch_log_groups" {
  value = [
    for group in aws_cloudwatch_log_group.container_insights :
    group.name
  ]
}