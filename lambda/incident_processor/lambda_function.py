"""
Lambda Function: Incident Processor
Processes CloudWatch Alarm events and sends them to n8n webhook for orchestration
"""

import json
import os
import urllib3
import logging
from datetime import datetime
from typing import Dict, Any

# Configure logging
logger = logging.getLogger()
logger.setLevel(logging.INFO)

# Initialize HTTP client
http = urllib3.PoolManager()

# Environment variables
N8N_WEBHOOK_URL = os.environ.get('N8N_WEBHOOK_URL')
ENVIRONMENT = os.environ.get('ENVIRONMENT', 'production')
PROJECT_NAME = os.environ.get('PROJECT_NAME', 'techops-sre-lab')


def generate_incident_id() -> str:
    """Generate unique incident ID"""
    timestamp = datetime.utcnow().strftime('%Y%m%d-%H%M%S')
    return f"inc-{timestamp}"


def parse_sns_message(event: Dict[str, Any]) -> Dict[str, Any]:
    """Parse SNS message from CloudWatch Alarm"""
    try:
        # Extract SNS message
        sns_message = event['Records'][0]['Sns']['Message']
        alarm_data = json.loads(sns_message)
        
        logger.info(f"Parsed SNS message: {json.dumps(alarm_data, indent=2)}")
        return alarm_data
    except (KeyError, json.JSONDecodeError) as e:
        logger.error(f"Error parsing SNS message: {str(e)}")
        raise


def extract_alarm_details(alarm_data: Dict[str, Any]) -> Dict[str, Any]:
    """Extract relevant details from CloudWatch Alarm"""
    try:
        # Extract trigger information
        trigger = alarm_data.get('Trigger', {})
        
        # Determine service name from alarm name or namespace
        alarm_name = alarm_data.get('AlarmName', 'unknown-service')
        service_name = alarm_name.replace('-error-rate-alarm', '').replace(f'{PROJECT_NAME}-', '')
        
        # Build incident payload
        incident = {
            'incident_id': generate_incident_id(),
            'timestamp': int(datetime.utcnow().timestamp()),
            'alarm_name': alarm_name,
            'alarm_description': alarm_data.get('AlarmDescription', ''),
            'service_name': service_name,
            'metric_name': trigger.get('MetricName', 'Unknown'),
            'metric_namespace': trigger.get('Namespace', 'Unknown'),
            'threshold': trigger.get('Threshold', 0),
            'current_value': None,  # Will be extracted from state reason
            'state': alarm_data.get('NewStateValue', 'UNKNOWN'),
            'state_reason': alarm_data.get('NewStateReason', ''),
            'region': alarm_data.get('Region', 'us-east-1'),
            'account_id': alarm_data.get('AWSAccountId', ''),
            'alarm_arn': alarm_data.get('AlarmArn', ''),
            'trigger': {
                'metric_name': trigger.get('MetricName', ''),
                'namespace': trigger.get('Namespace', ''),
                'statistic': trigger.get('Statistic', ''),
                'period': trigger.get('Period', 0),
                'evaluation_periods': trigger.get('EvaluationPeriods', 0),
                'comparison_operator': trigger.get('ComparisonOperator', '')
            },
            'log_group': f'/aws/ec2/{PROJECT_NAME}-app',
            'log_stream': 'application'
        }
        
        # Try to extract current value from state reason
        state_reason = alarm_data.get('NewStateReason', '')
        if 'datapoints' in state_reason.lower():
            try:
                # Parse something like "Threshold Crossed: 1 datapoint [12.0 (18/01/26 10:30:00)]"
                parts = state_reason.split('[')
                if len(parts) > 1:
                    value_str = parts[1].split(' ')[0]
                    incident['current_value'] = float(value_str)
            except (IndexError, ValueError) as e:
                logger.warning(f"Could not parse current value from state reason: {e}")
                incident['current_value'] = trigger.get('Threshold', 0) + 1
        else:
            incident['current_value'] = trigger.get('Threshold', 0) + 1
        
        return incident
        
    except Exception as e:
        logger.error(f"Error extracting alarm details: {str(e)}")
        raise


def send_to_n8n(incident: Dict[str, Any]) -> Dict[str, Any]:
    """Send incident data to n8n webhook"""
    try:
        if not N8N_WEBHOOK_URL:
            raise ValueError("N8N_WEBHOOK_URL environment variable not set")
        
        logger.info(f"Sending incident to n8n: {incident['incident_id']}")
        
        # Prepare payload
        payload = json.dumps(incident).encode('utf-8')
        
        # Send HTTP POST request
        response = http.request(
            'POST',
            N8N_WEBHOOK_URL,
            body=payload,
            headers={
                'Content-Type': 'application/json',
                'User-Agent': f'{PROJECT_NAME}-lambda-incident-processor'
            },
            timeout=10.0
        )
        
        logger.info(f"n8n response status: {response.status}")
        
        if response.status >= 200 and response.status < 300:
            response_data = json.loads(response.data.decode('utf-8'))
            logger.info(f"Successfully sent to n8n: {response_data}")
            return response_data
        else:
            logger.error(f"n8n returned error status: {response.status}")
            logger.error(f"Response: {response.data.decode('utf-8')}")
            raise Exception(f"n8n webhook returned status {response.status}")
            
    except Exception as e:
        logger.error(f"Error sending to n8n: {str(e)}")
        raise


def lambda_handler(event: Dict[str, Any], context: Any) -> Dict[str, Any]:
    """
    Main Lambda handler function
    
    Args:
        event: SNS event from CloudWatch Alarm
        context: Lambda context object
        
    Returns:
        Response dictionary with status and details
    """
    try:
        logger.info(f"Received event: {json.dumps(event, indent=2)}")
        
        # Parse SNS message
        alarm_data = parse_sns_message(event)
        
        # Extract alarm details
        incident = extract_alarm_details(alarm_data)
        
        # Send to n8n
        n8n_response = send_to_n8n(incident)
        
        # Return success response
        return {
            'statusCode': 200,
            'body': json.dumps({
                'message': 'Incident processed successfully',
                'incident_id': incident['incident_id'],
                'n8n_response': n8n_response
            })
        }
        
    except Exception as e:
        logger.error(f"Error processing incident: {str(e)}", exc_info=True)
        
        return {
            'statusCode': 500,
            'body': json.dumps({
                'message': 'Error processing incident',
                'error': str(e)
            })
        }
