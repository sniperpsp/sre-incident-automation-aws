#!/bin/bash
set -e

# Update system
dnf update -y

# Install CloudWatch Agent
dnf install -y amazon-cloudwatch-agent

# Install Python 3 and pip
dnf install -y python3 python3-pip

# Create application directory
mkdir -p /opt/log-generator
cd /opt/log-generator

# Create log generator application
cat > /opt/log-generator/app.py << 'EOF'
#!/usr/bin/env python3
import logging
import random
import time
import sys
from datetime import datetime

# Configure logging
logging.basicConfig(
    level=logging.INFO,
    format='%(asctime)s - %(name)s - %(levelname)s - %(message)s',
    handlers=[
        logging.StreamHandler(sys.stdout)
    ]
)

logger = logging.getLogger('${project_name}-app')

# Simulated services
SERVICES = ['api-gateway', 'user-service', 'payment-service', 'notification-service', 'database-proxy']

# Error scenarios
ERROR_SCENARIOS = [
    'Connection timeout to database',
    'Failed to authenticate user',
    'Payment gateway returned 500',
    'Rate limit exceeded',
    'Invalid request payload',
    'Service unavailable',
    'Memory allocation failed',
    'Disk space critical',
    'Network unreachable',
    'Certificate validation failed'
]

def generate_log():
    """Generate random log entries"""
    service = random.choice(SERVICES)
    
    # 70% INFO, 20% WARNING, 10% ERROR
    log_type = random.choices(
        ['INFO', 'WARNING', 'ERROR'],
        weights=[70, 20, 10]
    )[0]
    
    if log_type == 'INFO':
        messages = [
            f'Request processed successfully for {service}',
            f'Health check passed for {service}',
            f'Cache hit for {service}',
            f'User authenticated successfully',
            f'Transaction completed'
        ]
        logger.info(f'[{service}] {random.choice(messages)}')
    
    elif log_type == 'WARNING':
        messages = [
            f'High memory usage detected in {service}',
            f'Slow query detected in {service}',
            f'Retry attempt for {service}',
            f'Deprecated API endpoint used',
            f'Cache miss for {service}'
        ]
        logger.warning(f'[{service}] {random.choice(messages)}')
    
    else:  # ERROR
        error_msg = random.choice(ERROR_SCENARIOS)
        logger.error(f'[{service}] ERROR: {error_msg}')

def simulate_incident():
    """Simulate an incident with burst of errors"""
    logger.warning('SIMULATING INCIDENT - Generating error burst')
    service = random.choice(SERVICES)
    error_count = random.randint(10, 20)
    
    for i in range(error_count):
        error_msg = random.choice(ERROR_SCENARIOS)
        logger.error(f'[{service}] INCIDENT ERROR {i+1}/{error_count}: {error_msg}')
        time.sleep(0.5)
    
    logger.warning('INCIDENT SIMULATION COMPLETE')

def main():
    logger.info('Starting log generator application')
    logger.info(f'Monitoring services: {", ".join(SERVICES)}')
    
    iteration = 0
    while True:
        iteration += 1
        
        # Every 100 iterations (approximately 10 minutes), simulate an incident
        if iteration % 100 == 0:
            simulate_incident()
        else:
            # Generate normal logs
            for _ in range(random.randint(5, 15)):
                generate_log()
                time.sleep(random.uniform(0.1, 0.5))
        
        # Wait before next batch
        time.sleep(random.uniform(3, 7))

if __name__ == '__main__':
    main()
EOF

chmod +x /opt/log-generator/app.py

# Create systemd service
cat > /etc/systemd/system/log-generator.service << EOF
[Unit]
Description=Log Generator Application
After=network.target

[Service]
Type=simple
User=root
WorkingDirectory=/opt/log-generator
ExecStart=/usr/bin/python3 /opt/log-generator/app.py
Restart=always
RestartSec=10

[Install]
WantedBy=multi-user.target
EOF

# Configure CloudWatch Agent
cat > /opt/aws/amazon-cloudwatch-agent/etc/config.json << EOF
{
  "logs": {
    "logs_collected": {
      "files": {
        "collect_list": [
          {
            "file_path": "/var/log/messages",
            "log_group_name": "/aws/ec2/${project_name}-app",
            "log_stream_name": "{instance_id}/system",
            "timezone": "UTC"
          }
        ]
      }
    },
    "log_stream_name": "{instance_id}"
  },
  "metrics": {
    "namespace": "TechOpsLab/Application",
    "metrics_collected": {
      "cpu": {
        "measurement": [
          {
            "name": "cpu_usage_idle",
            "rename": "CPU_IDLE",
            "unit": "Percent"
          }
        ],
        "metrics_collection_interval": 60,
        "totalcpu": false
      },
      "disk": {
        "measurement": [
          {
            "name": "used_percent",
            "rename": "DISK_USED",
            "unit": "Percent"
          }
        ],
        "metrics_collection_interval": 60,
        "resources": [
          "*"
        ]
      },
      "mem": {
        "measurement": [
          {
            "name": "mem_used_percent",
            "rename": "MEM_USED",
            "unit": "Percent"
          }
        ],
        "metrics_collection_interval": 60
      }
    }
  }
}
EOF

# Start CloudWatch Agent
/opt/aws/amazon-cloudwatch-agent/bin/amazon-cloudwatch-agent-ctl \
    -a fetch-config \
    -m ec2 \
    -s \
    -c file:/opt/aws/amazon-cloudwatch-agent/etc/config.json

# Enable and start log generator service
systemctl daemon-reload
systemctl enable log-generator
systemctl start log-generator

# Create a script to manually trigger incidents
cat > /usr/local/bin/trigger-incident << 'TRIGGER_EOF'
#!/bin/bash
echo "Triggering manual incident..."
for i in {1..15}; do
    logger -t "${project_name}-app" "ERROR: Manual incident trigger - Error $i/15"
    sleep 1
done
echo "Incident triggered. Check CloudWatch for alarm."
TRIGGER_EOF

chmod +x /usr/local/bin/trigger-incident

echo "Application setup complete!"
