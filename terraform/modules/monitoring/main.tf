# CloudWatch Log Group
resource "aws_cloudwatch_log_group" "app_logs" {
  name              = var.log_group_name
  retention_in_days = 7

  tags = {
    Name = "${var.project_name}-app-logs"
  }
}

# CloudWatch Metric Filter for ERROR logs
resource "aws_cloudwatch_log_metric_filter" "error_count" {
  name           = "${var.project_name}-error-count-filter"
  log_group_name = aws_cloudwatch_log_group.app_logs.name
  pattern        = "[time, request_id, level = ERROR*, ...]"

  metric_transformation {
    name      = "ErrorCount"
    namespace = "TechOpsLab/Application"
    value     = "1"
    default_value = 0
  }
}

# CloudWatch Metric Filter for WARNING logs
resource "aws_cloudwatch_log_metric_filter" "warning_count" {
  name           = "${var.project_name}-warning-count-filter"
  log_group_name = aws_cloudwatch_log_group.app_logs.name
  pattern        = "[time, request_id, level = WARNING*, ...]"

  metric_transformation {
    name      = "WarningCount"
    namespace = "TechOpsLab/Application"
    value     = "1"
    default_value = 0
  }
}

# CloudWatch Alarm for ERROR rate
resource "aws_cloudwatch_metric_alarm" "error_rate" {
  alarm_name          = "${var.project_name}-app-error-rate-alarm"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = var.alarm_evaluation_periods
  metric_name         = "ErrorCount"
  namespace           = "TechOpsLab/Application"
  period              = var.alarm_period
  statistic           = "Sum"
  threshold           = var.alarm_threshold
  alarm_description   = "This metric monitors application error rate"
  treat_missing_data  = "notBreaching"

  alarm_actions = [data.aws_sns_topic.alarms.arn]
  ok_actions    = [data.aws_sns_topic.alarms.arn]

  dimensions = {}

  tags = {
    Name     = "${var.project_name}-error-rate-alarm"
    Severity = "HIGH"
  }
}

# CloudWatch Alarm for WARNING rate
resource "aws_cloudwatch_metric_alarm" "warning_rate" {
  alarm_name          = "${var.project_name}-app-warning-rate-alarm"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = var.alarm_evaluation_periods
  metric_name         = "WarningCount"
  namespace           = "TechOpsLab/Application"
  period              = var.alarm_period
  statistic           = "Sum"
  threshold           = var.alarm_threshold * 2
  alarm_description   = "This metric monitors application warning rate"
  treat_missing_data  = "notBreaching"

  alarm_actions = [data.aws_sns_topic.alarms.arn]

  dimensions = {}

  tags = {
    Name     = "${var.project_name}-warning-rate-alarm"
    Severity = "MEDIUM"
  }
}

# CloudWatch Dashboard
resource "aws_cloudwatch_dashboard" "main" {
  dashboard_name = "${var.project_name}-monitoring-dashboard"

  dashboard_body = jsonencode({
    widgets = [
      {
        type = "metric"
        properties = {
          metrics = [
            ["TechOpsLab/Application", "ErrorCount", { stat = "Sum", label = "Errors" }],
            [".", "WarningCount", { stat = "Sum", label = "Warnings" }]
          ]
          period = 300
          stat   = "Sum"
          region = data.aws_region.current.name
          title  = "Application Error and Warning Count"
          yAxis = {
            left = {
              min = 0
            }
          }
        }
      },
      {
        type = "metric"
        properties = {
          metrics = [
            ["AWS/EC2", "CPUUtilization", { stat = "Average", label = "CPU" }]
          ]
          period = 300
          stat   = "Average"
          region = data.aws_region.current.name
          title  = "EC2 CPU Utilization"
        }
      },
      {
        type = "log"
        properties = {
          query   = "SOURCE '${aws_cloudwatch_log_group.app_logs.name}' | fields @timestamp, @message | filter @message like /ERROR/ | sort @timestamp desc | limit 20"
          region  = data.aws_region.current.name
          title   = "Recent Errors"
        }
      },
      {
        type = "metric"
        properties = {
          metrics = [
            ["TechOpsLab/Application", "MEM_USED", { stat = "Average", label = "Memory" }],
            [".", "DISK_USED", { stat = "Average", label = "Disk" }]
          ]
          period = 300
          stat   = "Average"
          region = data.aws_region.current.name
          title  = "System Resources"
        }
      }
    ]
  })
}

# CloudWatch Composite Alarm (optional - for complex scenarios)
resource "aws_cloudwatch_composite_alarm" "critical_incident" {
  alarm_name          = "${var.project_name}-critical-incident-alarm"
  alarm_description   = "Composite alarm for critical incidents"
  actions_enabled     = true
  alarm_actions       = [data.aws_sns_topic.alarms.arn]

  alarm_rule = "ALARM(${aws_cloudwatch_metric_alarm.error_rate.alarm_name})"

  tags = {
    Name     = "${var.project_name}-critical-incident-alarm"
    Severity = "CRITICAL"
  }
}

# Data source for SNS topic (created in Lambda module)
data "aws_sns_topic" "alarms" {
  name = "${var.project_name}-alarms-topic"
}

data "aws_region" "current" {}
