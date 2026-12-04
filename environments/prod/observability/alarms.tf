resource "aws_sns_topic" "alerts" {
  name = "${local.name_prefix}-alerts"

  kms_master_key_id = "alias/aws/sns"
}

resource "aws_sns_topic_subscription" "email" {
  count = var.alert_email != "" ? 1 : 0

  topic_arn = aws_sns_topic.alerts.arn
  protocol  = "email"
  endpoint  = var.alert_email
}

data "aws_lb" "application" {
  name = local.ingress.alb_name
}

locals {
  alarm_metrics = {
    rds_cpu = {
      namespace  = "AWS/RDS"
      metric     = "CPUUtilization"
      statistic  = "Average"
      comparison = "GreaterThanThreshold"
      threshold  = 80

      dimensions = {
        DBInstanceIdentifier = local.database.db_instance_identifier
      }
    }

    rds_storage = {
      namespace  = "AWS/RDS"
      metric     = "FreeStorageSpace"
      statistic  = "Minimum"
      comparison = "LessThanThreshold"

      threshold = (
        var.rds_free_storage_threshold_gib * 1024 * 1024 * 1024
      )

      dimensions = {
        DBInstanceIdentifier = local.database.db_instance_identifier
      }
    }

    alb_target_errors = {
      namespace  = "AWS/ApplicationELB"
      metric     = "HTTPCode_Target_5XX_Count"
      statistic  = "Sum"
      comparison = "GreaterThanOrEqualToThreshold"
      threshold  = 10

      dimensions = {
        LoadBalancer = data.aws_lb.application.arn_suffix
      }
    }

    alb_errors = {
      namespace  = "AWS/ApplicationELB"
      metric     = "HTTPCode_ELB_5XX_Count"
      statistic  = "Sum"
      comparison = "GreaterThanOrEqualToThreshold"
      threshold  = 5

      dimensions = {
        LoadBalancer = data.aws_lb.application.arn_suffix
      }
    }
  }
}

resource "aws_cloudwatch_metric_alarm" "platform" {
  for_each = local.alarm_metrics

  alarm_name = "${local.name_prefix}-${each.key}"

  namespace   = each.value.namespace
  metric_name = each.value.metric

  comparison_operator = each.value.comparison
  threshold           = each.value.threshold
  statistic           = each.value.statistic

  period              = 300
  evaluation_periods  = 2
  datapoints_to_alarm = 2

  dimensions = each.value.dimensions

  treat_missing_data = "missing"

  alarm_actions = [
    aws_sns_topic.alerts.arn
  ]

  ok_actions = [
    aws_sns_topic.alerts.arn
  ]
}

resource "aws_cloudwatch_dashboard" "platform" {
  dashboard_name = "${local.name_prefix}-overview"

  dashboard_body = jsonencode({
    widgets = [
      for i, key in keys(local.alarm_metrics) : {
        type   = "metric"
        x      = (i % 2) * 12
        y      = floor(i / 2) * 6
        width  = 12
        height = 6

        properties = {
          title  = key
          region = var.aws_region
          view   = "timeSeries"
          period = 300
          stat   = local.alarm_metrics[key].statistic

          metrics = [
            concat(
              [
                local.alarm_metrics[key].namespace,
                local.alarm_metrics[key].metric
              ],

              flatten([
                for k, v in local.alarm_metrics[key].dimensions :
                [k, v]
              ])
            )
          ]
        }
      }
    ]
  })
}