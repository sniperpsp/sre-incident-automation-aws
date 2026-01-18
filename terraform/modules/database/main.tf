# DynamoDB Table for Incidents
resource "aws_dynamodb_table" "incidents" {
  name           = var.incidents_table_name
  billing_mode   = "PAY_PER_REQUEST" # On-demand pricing for variable workloads
  hash_key       = "incident_id"
  
  # Enable point-in-time recovery for production
  point_in_time_recovery {
    enabled = true
  }

  # Enable encryption at rest
  server_side_encryption {
    enabled = true
  }

  # Primary key
  attribute {
    name = "incident_id"
    type = "S"
  }

  # GSI attributes
  attribute {
    name = "service_name"
    type = "S"
  }

  attribute {
    name = "created_at"
    type = "N"
  }

  attribute {
    name = "severity"
    type = "S"
  }

  attribute {
    name = "status"
    type = "S"
  }

  # Global Secondary Index for querying by service and time
  global_secondary_index {
    name            = "service-time-index"
    hash_key        = "service_name"
    range_key       = "created_at"
    projection_type = "ALL"
  }

  # Global Secondary Index for querying by severity
  global_secondary_index {
    name            = "severity-time-index"
    hash_key        = "severity"
    range_key       = "created_at"
    projection_type = "ALL"
  }

  # Global Secondary Index for querying by status
  global_secondary_index {
    name            = "status-time-index"
    hash_key        = "status"
    range_key       = "created_at"
    projection_type = "ALL"
  }

  # Enable TTL for automatic cleanup of old incidents (optional)
  ttl {
    attribute_name = "ttl"
    enabled        = true
  }

  # Enable streams for real-time processing (optional)
  stream_enabled   = true
  stream_view_type = "NEW_AND_OLD_IMAGES"

  tags = {
    Name        = "${var.project_name}-incidents-table"
    Environment = var.environment
  }
}

# CloudWatch Alarms for DynamoDB
resource "aws_cloudwatch_metric_alarm" "dynamodb_read_throttle" {
  alarm_name          = "${var.project_name}-dynamodb-read-throttle"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = 2
  metric_name         = "ReadThrottleEvents"
  namespace           = "AWS/DynamoDB"
  period              = 300
  statistic           = "Sum"
  threshold           = 10
  alarm_description   = "This metric monitors DynamoDB read throttle events"
  treat_missing_data  = "notBreaching"

  dimensions = {
    TableName = aws_dynamodb_table.incidents.name
  }

  tags = {
    Name = "${var.project_name}-dynamodb-read-throttle-alarm"
  }
}

resource "aws_cloudwatch_metric_alarm" "dynamodb_write_throttle" {
  alarm_name          = "${var.project_name}-dynamodb-write-throttle"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = 2
  metric_name         = "WriteThrottleEvents"
  namespace           = "AWS/DynamoDB"
  period              = 300
  statistic           = "Sum"
  threshold           = 10
  alarm_description   = "This metric monitors DynamoDB write throttle events"
  treat_missing_data  = "notBreaching"

  dimensions = {
    TableName = aws_dynamodb_table.incidents.name
  }

  tags = {
    Name = "${var.project_name}-dynamodb-write-throttle-alarm"
  }
}
