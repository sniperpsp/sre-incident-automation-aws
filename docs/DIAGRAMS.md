# Diagramas de Arquitetura

## 🏗️ Diagrama de Infraestrutura

```
┌─────────────────────────────────────────────────────────────────────────────┐
│                                  AWS Cloud                                   │
│                                                                              │
│  ┌────────────────────────────────────────────────────────────────────────┐ │
│  │                        VPC (10.0.0.0/16)                                │ │
│  │                                                                          │ │
│  │  ┌──────────────────────────────────────────────────────────────────┐  │ │
│  │  │              Public Subnet (10.0.1.0/24)                         │  │ │
│  │  │                                                                   │  │ │
│  │  │  ┌─────────────────┐      ┌─────────────────┐                   │  │ │
│  │  │  │ Internet Gateway│      │  NAT Gateway    │                   │  │ │
│  │  │  │                 │      │  (EIP)          │                   │  │ │
│  │  │  └────────┬────────┘      └────────┬────────┘                   │  │ │
│  │  │           │                        │                             │  │ │
│  │  │  ┌────────▼────────┐                                            │  │ │
│  │  │  │  Grafana EC2    │                                            │  │ │
│  │  │  │  (t3.small)     │                                            │  │ │
│  │  │  │  Port: 3000     │                                            │  │ │
│  │  │  │  Public IP      │                                            │  │ │
│  │  │  └─────────────────┘                                            │  │ │
│  │  └───────────────────────────────────────────────────────────────────┘  │ │
│  │                                                                          │ │
│  │  ┌──────────────────────────────────────────────────────────────────┐  │ │
│  │  │           Private Subnet 1 (10.0.10.0/24)                        │  │ │
│  │  │                                                                   │  │ │
│  │  │  ┌─────────────────┐                                            │  │ │
│  │  │  │   App EC2       │                                            │  │ │
│  │  │  │   (t3.small)    │                                            │  │ │
│  │  │  │   Log Generator │                                            │  │ │
│  │  │  │   Private IP    │                                            │  │ │
│  │  │  └────────┬────────┘                                            │  │ │
│  │  │           │                                                      │  │ │
│  │  │           │ CloudWatch                                           │  │ │
│  │  │           │ Agent                                                │  │ │
│  │  └───────────┼──────────────────────────────────────────────────────┘  │ │
│  │              │                                                          │ │
│  │  ┌───────────▼──────────────────────────────────────────────────────┐  │ │
│  │  │           Private Subnet 2 (10.0.11.0/24)                        │  │ │
│  │  │                                                                   │  │ │
│  │  │  ┌─────────────────┐                                            │  │ │
│  │  │  │   n8n EC2       │                                            │  │ │
│  │  │  │   (t3.medium)   │                                            │  │ │
│  │  │  │   Docker        │                                            │  │ │
│  │  │  │   Port: 5678    │                                            │  │ │
│  │  │  │   EIP           │                                            │  │ │
│  │  │  └─────────────────┘                                            │  │ │
│  │  └──────────────────────────────────────────────────────────────────┘  │ │
│  │                                                                          │ │
│  │  ┌──────────────────────────────────────────────────────────────────┐  │ │
│  │  │           Private Subnet 3 (10.0.12.0/24)                        │  │ │
│  │  │                                                                   │  │ │
│  │  │  ┌─────────────────┐                                            │  │ │
│  │  │  │  Lambda Function│                                            │  │ │
│  │  │  │  (Python 3.11)  │                                            │  │ │
│  │  │  │  Incident       │                                            │  │ │
│  │  │  │  Processor      │                                            │  │ │
│  │  │  └─────────────────┘                                            │  │ │
│  │  └──────────────────────────────────────────────────────────────────┘  │ │
│  │                                                                          │ │
│  │  ┌──────────────────────────────────────────────────────────────────┐  │ │
│  │  │                    VPC Endpoints                                  │  │ │
│  │  │  • DynamoDB Endpoint                                             │  │ │
│  │  │  • CloudWatch Logs Endpoint                                      │  │ │
│  │  │  • S3 Endpoint                                                   │  │ │
│  │  └──────────────────────────────────────────────────────────────────┘  │ │
│  └──────────────────────────────────────────────────────────────────────┘ │
│                                                                              │
│  ┌──────────────────────────────────────────────────────────────────────┐ │
│  │                       Managed Services                                │ │
│  │                                                                        │ │
│  │  ┌─────────────┐  ┌─────────────┐  ┌─────────────┐  ┌────────────┐ │ │
│  │  │ CloudWatch  │  │ DynamoDB    │  │   SNS       │  │    IAM     │ │ │
│  │  │ Logs/Alarms │  │  incidents  │  │   Topic     │  │   Roles    │ │ │
│  │  └─────────────┘  └─────────────┘  └─────────────┘  └────────────┘ │ │
│  └──────────────────────────────────────────────────────────────────────┘ │
└─────────────────────────────────────────────────────────────────────────────┘
```

## 🔄 Diagrama de Fluxo de Dados

```
┌─────────────┐
│   App EC2   │
│             │
│ logger.error│
│   (Python)  │
└──────┬──────┘
       │
       │ stdout/stderr
       ▼
┌─────────────────┐
│ CloudWatch Agent│
└──────┬──────────┘
       │
       │ PutLogEvents API
       ▼
┌──────────────────────────────┐
│   CloudWatch Logs            │
│   /aws/ec2/techops-sre-lab   │
└──────┬───────────────────────┘
       │
       │ Metric Filter
       │ Pattern: ERROR
       ▼
┌──────────────────────────────┐
│   CloudWatch Metric          │
│   TechOpsLab/Application     │
│   ErrorCount                 │
└──────┬───────────────────────┘
       │
       │ Evaluation
       ▼
┌──────────────────────────────┐
│   CloudWatch Alarm           │
│   Threshold: ErrorCount > 5  │
│   Period: 5 minutes          │
└──────┬───────────────────────┘
       │
       │ State: ALARM
       ▼
┌──────────────────────────────┐
│   SNS Topic                  │
│   techops-sre-lab-alarms     │
└──────┬───────────────────────┘
       │
       │ Trigger
       ▼
┌──────────────────────────────┐
│   Lambda Function            │
│   incident-processor         │
│                              │
│   1. Parse SNS message       │
│   2. Extract alarm details   │
│   3. Generate incident_id    │
│   4. Build payload           │
└──────┬───────────────────────┘
       │
       │ HTTP POST
       │ JSON payload
       ▼
┌──────────────────────────────┐
│   n8n Webhook                │
│   http://n8n:5678/webhook/   │
│   incident                   │
└──────┬───────────────────────┘
       │
       │ Workflow Execution
       ▼
┌──────────────────────────────┐
│   n8n Workflow               │
│                              │
│   Node 1: Receive Webhook    │
│   Node 2: Classify Severity  │
│   Node 3: Save to DynamoDB   │
│   Node 4: Send Alert         │
│   Node 5: Respond            │
└──────┬───────────────────────┘
       │
       │ PutItem API
       ▼
┌──────────────────────────────┐
│   DynamoDB Table             │
│   incidents                  │
│                              │
│   - incident_id (PK)         │
│   - service_name             │
│   - severity                 │
│   - status                   │
│   - created_at               │
│   - metadata                 │
└──────┬───────────────────────┘
       │
       │ Query/Scan API
       ▼
┌──────────────────────────────┐
│   Grafana                    │
│                              │
│   Dashboard 1: Overview      │
│   Dashboard 2: Service Health│
│                              │
│   Datasource: DynamoDB       │
└──────────────────────────────┘
```

## 🔐 Diagrama de Segurança

```
┌─────────────────────────────────────────────────────────────┐
│                    Security Layers                           │
└─────────────────────────────────────────────────────────────┘

Layer 1: Network Security
┌─────────────────────────────────────────────────────────────┐
│                                                              │
│  Internet ──► Internet Gateway ──► Public Subnet            │
│                                     │                        │
│                                     ├─► Grafana (SG: 3000)  │
│                                     │                        │
│                                     └─► NAT Gateway          │
│                                           │                  │
│                                           ▼                  │
│                                     Private Subnets          │
│                                     │                        │
│                                     ├─► App (SG: SSH only)  │
│                                     ├─► n8n (SG: 5678)      │
│                                     └─► Lambda (SG: egress) │
│                                                              │
└─────────────────────────────────────────────────────────────┘

Layer 2: IAM Security
┌─────────────────────────────────────────────────────────────┐
│                                                              │
│  EC2 Instance Profile                                       │
│  ├─► CloudWatch Logs: PutLogEvents                         │
│  ├─► DynamoDB: PutItem, Query, Scan                        │
│  └─► SSM: Managed Instance Core                            │
│                                                              │
│  Lambda Execution Role                                      │
│  ├─► CloudWatch Logs: CreateLogStream                      │
│  ├─► VPC: CreateNetworkInterface                           │
│  └─► DynamoDB: PutItem (optional)                          │
│                                                              │
└─────────────────────────────────────────────────────────────┘

Layer 3: Encryption
┌─────────────────────────────────────────────────────────────┐
│                                                              │
│  At Rest:                                                   │
│  ├─► EBS Volumes: Encrypted                                │
│  ├─► DynamoDB: Server-side encryption                      │
│  └─► CloudWatch Logs: Encrypted by default                 │
│                                                              │
│  In Transit:                                                │
│  ├─► HTTPS for all AWS API calls                           │
│  ├─► VPC Endpoints for internal traffic                    │
│  └─► TLS for webhook communication                         │
│                                                              │
└─────────────────────────────────────────────────────────────┘

Layer 4: Access Control
┌─────────────────────────────────────────────────────────────┐
│                                                              │
│  Grafana:                                                   │
│  └─► Basic Auth (admin/password)                           │
│                                                              │
│  n8n:                                                       │
│  └─► Basic Auth (admin/password)                           │
│                                                              │
│  EC2 Instances:                                             │
│  └─► SSH Key Pair authentication                           │
│                                                              │
│  AWS Resources:                                             │
│  └─► IAM policies (least privilege)                        │
│                                                              │
└─────────────────────────────────────────────────────────────┘
```

## 📊 Diagrama de Monitoramento

```
┌─────────────────────────────────────────────────────────────┐
│              Monitoring & Observability Stack                │
└─────────────────────────────────────────────────────────────┘

Application Metrics
┌─────────────────────────────────────────────────────────────┐
│                                                              │
│  App EC2 ──► CloudWatch Agent ──► CloudWatch Metrics        │
│              │                                               │
│              ├─► CPU Utilization                            │
│              ├─► Memory Usage                               │
│              ├─► Disk Usage                                 │
│              └─► Custom Metrics                             │
│                                                              │
└─────────────────────────────────────────────────────────────┘

Log Aggregation
┌─────────────────────────────────────────────────────────────┐
│                                                              │
│  App Logs ──► CloudWatch Logs ──► Metric Filters            │
│                                    │                         │
│                                    ├─► ErrorCount           │
│                                    └─► WarningCount         │
│                                                              │
└─────────────────────────────────────────────────────────────┘

Alerting Pipeline
┌─────────────────────────────────────────────────────────────┐
│                                                              │
│  Metric ──► Alarm ──► SNS ──► Lambda ──► n8n ──► Actions   │
│                                                   │          │
│                                                   ├─► Alert │
│                                                   └─► Store │
│                                                              │
└─────────────────────────────────────────────────────────────┘

Visualization
┌─────────────────────────────────────────────────────────────┐
│                                                              │
│  DynamoDB ──► Grafana Dashboards                            │
│               │                                              │
│               ├─► Incidents Overview                        │
│               ├─► Service Health                            │
│               └─► Timeline Analysis                         │
│                                                              │
│  CloudWatch ──► CloudWatch Dashboard                        │
│                 │                                            │
│                 ├─► Error/Warning Count                     │
│                 ├─► System Resources                        │
│                 └─► Recent Errors                           │
│                                                              │
└─────────────────────────────────────────────────────────────┘
```

## 🔄 Diagrama de Incident Lifecycle

```
┌─────────────────────────────────────────────────────────────┐
│              Incident Management Lifecycle                   │
└─────────────────────────────────────────────────────────────┘

1. Detection
   ┌──────────────┐
   │ Error occurs │
   │ in App       │
   └──────┬───────┘
          │
          ▼
   ┌──────────────┐
   │ Log generated│
   └──────┬───────┘
          │
          ▼
   ┌──────────────┐
   │ Metric       │
   │ incremented  │
   └──────┬───────┘
          │
          ▼

2. Alerting
   ┌──────────────┐
   │ Threshold    │
   │ exceeded     │
   └──────┬───────┘
          │
          ▼
   ┌──────────────┐
   │ Alarm        │
   │ triggered    │
   └──────┬───────┘
          │
          ▼

3. Processing
   ┌──────────────┐
   │ Lambda       │
   │ invoked      │
   └──────┬───────┘
          │
          ▼
   ┌──────────────┐
   │ Incident     │
   │ created      │
   └──────┬───────┘
          │
          ▼

4. Orchestration
   ┌──────────────┐
   │ n8n receives │
   │ webhook      │
   └──────┬───────┘
          │
          ▼
   ┌──────────────┐
   │ Classify     │
   │ severity     │
   └──────┬───────┘
          │
          ▼
   ┌──────────────┐
   │ Route to     │
   │ appropriate  │
   │ team         │
   └──────┬───────┘
          │
          ▼

5. Persistence
   ┌──────────────┐
   │ Save to      │
   │ DynamoDB     │
   └──────┬───────┘
          │
          ▼
   ┌──────────────┐
   │ Status: OPEN │
   └──────┬───────┘
          │
          ▼

6. Resolution
   ┌──────────────┐
   │ Team         │
   │ investigates │
   └──────┬───────┘
          │
          ▼
   ┌──────────────┐
   │ Issue        │
   │ resolved     │
   └──────┬───────┘
          │
          ▼
   ┌──────────────┐
   │ Update       │
   │ DynamoDB     │
   │ Status:      │
   │ RESOLVED     │
   └──────┬───────┘
          │
          ▼

7. Analysis
   ┌──────────────┐
   │ Grafana      │
   │ dashboards   │
   └──────┬───────┘
          │
          ▼
   ┌──────────────┐
   │ Calculate    │
   │ MTTR, MTTD   │
   └──────┬───────┘
          │
          ▼
   ┌──────────────┐
   │ Identify     │
   │ trends       │
   └──────────────┘
```

## 💰 Diagrama de Custos

```
┌─────────────────────────────────────────────────────────────┐
│                  Monthly Cost Breakdown                      │
└─────────────────────────────────────────────────────────────┘

Compute
┌────────────────────────────────────┐
│ EC2 Instances                      │
│ ├─ App (t3.small)      ~$15/month │
│ ├─ n8n (t3.medium)     ~$30/month │
│ └─ Grafana (t3.small)  ~$15/month │
│                                    │
│ Total Compute:         ~$60/month │
└────────────────────────────────────┘

Networking
┌────────────────────────────────────┐
│ Network Resources                  │
│ ├─ NAT Gateway         ~$32/month │
│ ├─ Data Transfer       ~$5/month  │
│ └─ Elastic IPs         ~$3/month  │
│                                    │
│ Total Network:         ~$40/month │
└────────────────────────────────────┘

Storage & Database
┌────────────────────────────────────┐
│ Data Storage                       │
│ ├─ EBS Volumes         ~$7/month  │
│ ├─ DynamoDB            ~$5/month  │
│ └─ Snapshots           ~$2/month  │
│                                    │
│ Total Storage:         ~$14/month │
└────────────────────────────────────┘

Monitoring & Serverless
┌────────────────────────────────────┐
│ Observability                      │
│ ├─ CloudWatch Logs     ~$5/month  │
│ ├─ CloudWatch Metrics  ~$3/month  │
│ ├─ Lambda              ~$1/month  │
│ └─ SNS                 ~$0.5/month│
│                                    │
│ Total Monitoring:      ~$10/month │
└────────────────────────────────────┘

┌────────────────────────────────────┐
│ TOTAL ESTIMATED COST: ~$124/month │
└────────────────────────────────────┘

Cost Optimization Tips:
• Use Reserved Instances for 40% savings
• Stop instances when not in use
• Use Spot Instances for non-critical workloads
• Enable S3 lifecycle policies
• Monitor and delete unused resources
```

---

**Última Atualização**: 2026-01-18
