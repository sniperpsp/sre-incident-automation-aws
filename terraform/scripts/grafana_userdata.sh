#!/bin/bash
set -e

# Update system
dnf update -y

# Install required packages
dnf install -y wget curl

# Install Grafana
cat > /etc/yum.repos.d/grafana.repo << 'EOF'
[grafana]
name=grafana
baseurl=https://rpm.grafana.com
repo_gpgcheck=1
enabled=1
gpgcheck=1
gpgkey=https://rpm.grafana.com/gpg.key
sslverify=1
sslcacert=/etc/pki/tls/certs/ca-bundle.crt
EOF

dnf install -y grafana

# Install Grafana DynamoDB plugin
grafana-cli plugins install grafana-dynamodb-datasource

# Configure Grafana
cat > /etc/grafana/grafana.ini << 'GRAFANA_EOF'
[server]
protocol = http
http_addr = 0.0.0.0
http_port = 3000
domain = localhost
root_url = %(protocol)s://%(domain)s:%(http_port)s/

[security]
admin_user = admin
admin_password = TechOps2026!
secret_key = SW2YcwTIb9zpOOhoPsMm

[auth.anonymous]
enabled = false

[analytics]
reporting_enabled = false
check_for_updates = true

[log]
mode = console
level = info

[paths]
data = /var/lib/grafana
logs = /var/log/grafana
plugins = /var/lib/grafana/plugins
provisioning = /etc/grafana/provisioning
GRAFANA_EOF

# Create provisioning directories
mkdir -p /etc/grafana/provisioning/{datasources,dashboards,notifiers}

# Get AWS region
REGION=$(ec2-metadata --availability-zone | cut -d " " -f 2 | sed 's/[a-z]$//')

# Configure DynamoDB datasource
cat > /etc/grafana/provisioning/datasources/dynamodb.yml << EOF
apiVersion: 1

datasources:
  - name: DynamoDB-Incidents
    type: grafana-dynamodb-datasource
    access: proxy
    isDefault: true
    jsonData:
      authType: default
      defaultRegion: ${REGION}
      assumeRoleArn: ''
    editable: true
EOF

# Configure dashboard provisioning
cat > /etc/grafana/provisioning/dashboards/default.yml << 'EOF'
apiVersion: 1

providers:
  - name: 'Default'
    orgId: 1
    folder: ''
    type: file
    disableDeletion: false
    updateIntervalSeconds: 10
    allowUiUpdates: true
    options:
      path: /var/lib/grafana/dashboards
EOF

# Create dashboards directory
mkdir -p /var/lib/grafana/dashboards

# Create Incidents Overview Dashboard
cat > /var/lib/grafana/dashboards/incidents_overview.json << 'DASHBOARD_EOF'
{
  "dashboard": {
    "title": "Incidents Overview",
    "tags": ["incidents", "sre", "techops"],
    "timezone": "browser",
    "schemaVersion": 16,
    "version": 0,
    "refresh": "30s",
    "panels": [
      {
        "id": 1,
        "title": "Total Incidents (Last 24h)",
        "type": "stat",
        "gridPos": {"h": 8, "w": 6, "x": 0, "y": 0},
        "targets": [
          {
            "refId": "A",
            "queryType": "scan",
            "table": "${dynamodb_table_name}"
          }
        ],
        "options": {
          "graphMode": "area",
          "colorMode": "value"
        }
      },
      {
        "id": 2,
        "title": "Incidents by Severity",
        "type": "piechart",
        "gridPos": {"h": 8, "w": 6, "x": 6, "y": 0},
        "targets": [
          {
            "refId": "A",
            "queryType": "scan",
            "table": "${dynamodb_table_name}"
          }
        ]
      },
      {
        "id": 3,
        "title": "Open vs Resolved",
        "type": "bargauge",
        "gridPos": {"h": 8, "w": 6, "x": 12, "y": 0},
        "targets": [
          {
            "refId": "A",
            "queryType": "scan",
            "table": "${dynamodb_table_name}"
          }
        ]
      },
      {
        "id": 4,
        "title": "Incidents Timeline",
        "type": "timeseries",
        "gridPos": {"h": 8, "w": 24, "x": 0, "y": 8},
        "targets": [
          {
            "refId": "A",
            "queryType": "scan",
            "table": "${dynamodb_table_name}"
          }
        ]
      },
      {
        "id": 5,
        "title": "Incidents by Service",
        "type": "table",
        "gridPos": {"h": 8, "w": 12, "x": 0, "y": 16},
        "targets": [
          {
            "refId": "A",
            "queryType": "scan",
            "table": "${dynamodb_table_name}"
          }
        ]
      },
      {
        "id": 6,
        "title": "Recent Critical Incidents",
        "type": "table",
        "gridPos": {"h": 8, "w": 12, "x": 12, "y": 16},
        "targets": [
          {
            "refId": "A",
            "queryType": "query",
            "table": "${dynamodb_table_name}",
            "index": "severity-time-index"
          }
        ]
      }
    ]
  }
}
DASHBOARD_EOF

# Create Service Health Dashboard
cat > /var/lib/grafana/dashboards/service_health.json << 'DASHBOARD2_EOF'
{
  "dashboard": {
    "title": "Service Health Dashboard",
    "tags": ["services", "health", "sre"],
    "timezone": "browser",
    "schemaVersion": 16,
    "version": 0,
    "refresh": "1m",
    "panels": [
      {
        "id": 1,
        "title": "Service Error Rate",
        "type": "timeseries",
        "gridPos": {"h": 8, "w": 24, "x": 0, "y": 0},
        "targets": [
          {
            "refId": "A",
            "queryType": "query",
            "table": "${dynamodb_table_name}",
            "index": "service-time-index"
          }
        ]
      },
      {
        "id": 2,
        "title": "MTTR by Service",
        "type": "bargauge",
        "gridPos": {"h": 8, "w": 12, "x": 0, "y": 8},
        "targets": [
          {
            "refId": "A",
            "queryType": "scan",
            "table": "${dynamodb_table_name}"
          }
        ]
      },
      {
        "id": 3,
        "title": "Incident Count by Service",
        "type": "barchart",
        "gridPos": {"h": 8, "w": 12, "x": 12, "y": 8},
        "targets": [
          {
            "refId": "A",
            "queryType": "scan",
            "table": "${dynamodb_table_name}"
          }
        ]
      }
    ]
  }
}
DASHBOARD2_EOF

# Set permissions
chown -R grafana:grafana /var/lib/grafana
chown -R grafana:grafana /etc/grafana

# Enable and start Grafana
systemctl daemon-reload
systemctl enable grafana-server
systemctl start grafana-server

# Wait for Grafana to start
sleep 15

echo "Grafana setup complete!"
echo "Access Grafana at: http://$(ec2-metadata --public-ipv4 | cut -d " " -f 2):3000"
echo "Username: admin"
echo "Password: TechOps2026!"
