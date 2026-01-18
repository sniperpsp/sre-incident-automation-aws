#!/bin/bash
set -e

# Update system
dnf update -y

# Install Docker
dnf install -y docker
systemctl enable docker
systemctl start docker

# Install Docker Compose
curl -L "https://github.com/docker/compose/releases/latest/download/docker-compose-$(uname -s)-$(uname -m)" -o /usr/local/bin/docker-compose
chmod +x /usr/local/bin/docker-compose

# Create n8n directory
mkdir -p /opt/n8n/{data,workflows}
cd /opt/n8n

# Get instance metadata
INSTANCE_ID=$(ec2-metadata --instance-id | cut -d " " -f 2)
REGION=$(ec2-metadata --availability-zone | cut -d " " -f 2 | sed 's/[a-z]$//')

# Create docker-compose.yml
cat > /opt/n8n/docker-compose.yml << 'EOF'
version: '3.8'

services:
  n8n:
    image: n8nio/n8n:latest
    container_name: n8n
    restart: unless-stopped
    ports:
      - "5678:5678"
    environment:
      - N8N_BASIC_AUTH_ACTIVE=true
      - N8N_BASIC_AUTH_USER=admin
      - N8N_BASIC_AUTH_PASSWORD=TechOps2026!
      - N8N_HOST=0.0.0.0
      - N8N_PORT=5678
      - N8N_PROTOCOL=http
      - WEBHOOK_URL=http://localhost:5678/
      - GENERIC_TIMEZONE=America/Sao_Paulo
      - N8N_LOG_LEVEL=info
      - N8N_LOG_OUTPUT=console
      - EXECUTIONS_DATA_SAVE_ON_ERROR=all
      - EXECUTIONS_DATA_SAVE_ON_SUCCESS=all
      - EXECUTIONS_DATA_SAVE_MANUAL_EXECUTIONS=true
      - AWS_DEFAULT_REGION=${REGION}
      - DYNAMODB_TABLE_NAME=${dynamodb_table_name}
    volumes:
      - ./data:/home/node/.n8n
      - ./workflows:/workflows
    healthcheck:
      test: ["CMD", "wget", "--spider", "-q", "http://localhost:5678/healthz"]
      interval: 30s
      timeout: 10s
      retries: 3
      start_period: 40s
EOF

# Create initial workflow for incident processing
cat > /opt/n8n/workflows/incident_orchestration.json << 'WORKFLOW_EOF'
{
  "name": "Incident Orchestration",
  "nodes": [
    {
      "parameters": {
        "httpMethod": "POST",
        "path": "incident",
        "responseMode": "responseNode",
        "options": {}
      },
      "id": "webhook-node",
      "name": "Webhook",
      "type": "n8n-nodes-base.webhook",
      "typeVersion": 1,
      "position": [250, 300],
      "webhookId": "incident-webhook"
    },
    {
      "parameters": {
        "functionCode": "// Classify incident severity based on error count and alarm state\nconst incident = $input.item.json;\n\nlet severity = 'LOW';\nconst errorCount = incident.current_value || 0;\nconst threshold = incident.threshold || 5;\n\nif (errorCount >= threshold * 3) {\n  severity = 'CRITICAL';\n} else if (errorCount >= threshold * 2) {\n  severity = 'HIGH';\n} else if (errorCount >= threshold) {\n  severity = 'MEDIUM';\n}\n\n// Determine status\nconst status = incident.state === 'ALARM' ? 'OPEN' : 'RESOLVED';\n\n// Create enriched incident object\nconst enrichedIncident = {\n  incident_id: incident.incident_id,\n  service_name: incident.service_name,\n  severity: severity,\n  error_count: errorCount,\n  source: incident.alarm_arn,\n  status: status,\n  created_at: Math.floor(Date.now() / 1000),\n  resolved_at: status === 'RESOLVED' ? Math.floor(Date.now() / 1000) : null,\n  error_message: incident.state_reason,\n  metadata: {\n    alarm_name: incident.alarm_name,\n    metric_name: incident.metric_name,\n    threshold: threshold,\n    region: incident.region,\n    account_id: incident.account_id\n  }\n};\n\nreturn { json: enrichedIncident };"
      },
      "id": "classify-severity",
      "name": "Classify Severity",
      "type": "n8n-nodes-base.function",
      "typeVersion": 1,
      "position": [450, 300]
    },
    {
      "parameters": {
        "operation": "create",
        "tableName": "${dynamodb_table_name}",
        "item": "={{ $json }}"
      },
      "id": "save-to-dynamodb",
      "name": "Save to DynamoDB",
      "type": "n8n-nodes-base.awsDynamoDB",
      "typeVersion": 1,
      "position": [650, 300]
    },
    {
      "parameters": {
        "functionCode": "// Send alert notification (simulated)\nconst incident = $input.item.json;\n\nconst alertMessage = {\n  title: `[${incident.severity}] Incident Detected`,\n  service: incident.service_name,\n  error_count: incident.error_count,\n  message: incident.error_message,\n  incident_id: incident.incident_id,\n  timestamp: new Date(incident.created_at * 1000).toISOString(),\n  action_required: incident.severity === 'CRITICAL' || incident.severity === 'HIGH'\n};\n\nconsole.log('ALERT:', JSON.stringify(alertMessage, null, 2));\n\nreturn { json: alertMessage };"
      },
      "id": "send-alert",
      "name": "Send Alert",
      "type": "n8n-nodes-base.function",
      "typeVersion": 1,
      "position": [650, 500]
    },
    {
      "parameters": {
        "respondWith": "json",
        "responseBody": "={{ { \"success\": true, \"incident_id\": $json.incident_id, \"severity\": $json.severity } }}"
      },
      "id": "respond-to-webhook",
      "name": "Respond to Webhook",
      "type": "n8n-nodes-base.respondToWebhook",
      "typeVersion": 1,
      "position": [850, 300]
    }
  ],
  "connections": {
    "Webhook": {
      "main": [
        [
          {
            "node": "Classify Severity",
            "type": "main",
            "index": 0
          }
        ]
      ]
    },
    "Classify Severity": {
      "main": [
        [
          {
            "node": "Save to DynamoDB",
            "type": "main",
            "index": 0
          },
          {
            "node": "Send Alert",
            "type": "main",
            "index": 0
          }
        ]
      ]
    },
    "Save to DynamoDB": {
      "main": [
        [
          {
            "node": "Respond to Webhook",
            "type": "main",
            "index": 0
          }
        ]
      ]
    }
  },
  "active": true,
  "settings": {},
  "tags": []
}
WORKFLOW_EOF

# Set permissions
chown -R 1000:1000 /opt/n8n

# Start n8n
docker-compose up -d

# Wait for n8n to be healthy
echo "Waiting for n8n to start..."
sleep 30

# Create systemd service for auto-start
cat > /etc/systemd/system/n8n.service << 'SERVICE_EOF'
[Unit]
Description=n8n Workflow Automation
Requires=docker.service
After=docker.service

[Service]
Type=oneshot
RemainAfterExit=yes
WorkingDirectory=/opt/n8n
ExecStart=/usr/local/bin/docker-compose up -d
ExecStop=/usr/local/bin/docker-compose down
TimeoutStartSec=0

[Install]
WantedBy=multi-user.target
SERVICE_EOF

systemctl daemon-reload
systemctl enable n8n

echo "n8n setup complete!"
echo "Access n8n at: http://$(ec2-metadata --public-ipv4 | cut -d " " -f 2):5678"
echo "Username: admin"
echo "Password: TechOps2026!"
