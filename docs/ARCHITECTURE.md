# Arquitetura Detalhada - TechOps/SRE Lab

## 🎯 Objetivos do Projeto

1. **Detecção Automática de Incidentes**: Monitorar aplicações em tempo real
2. **Orquestração Inteligente**: Classificar e rotear incidentes automaticamente
3. **Persistência Histórica**: Armazenar dados para análise e compliance
4. **Visualização e Análise**: Dashboards para tomada de decisão
5. **Escalabilidade**: Arquitetura preparada para crescimento

---

## 🏛️ Decisões Arquiteturais

### Por que EC2 ao invés de ECS/Fargate?

**n8n e Grafana em EC2**:
- ✅ Controle total sobre configuração
- ✅ Facilidade de debug e troubleshooting
- ✅ Menor complexidade operacional para lab
- ✅ Custo mais previsível
- ✅ Acesso direto via SSH para manutenção

**Quando usar ECS/Fargate**:
- Múltiplas instâncias com auto-scaling
- Deploy frequente de novas versões
- Necessidade de orquestração complexa

### Por que DynamoDB ao invés de RDS?

**DynamoDB**:
- ✅ Serverless e fully managed
- ✅ Escalabilidade automática
- ✅ Pay-per-request (ideal para workloads variáveis)
- ✅ Baixa latência consistente
- ✅ Integração nativa com Lambda e n8n
- ✅ Backup automático e point-in-time recovery

**Quando usar RDS**:
- Queries SQL complexas
- Joins entre múltiplas tabelas
- Necessidade de transações ACID complexas

### Por que Lambda ao invés de processamento direto?

**Lambda**:
- ✅ Serverless - sem gerenciamento de servidores
- ✅ Escala automaticamente
- ✅ Pay-per-invocation
- ✅ Integração nativa com CloudWatch Alarms
- ✅ Isolamento de responsabilidades

### Por que n8n ao invés de Step Functions?

**n8n**:
- ✅ Interface visual para workflows
- ✅ Fácil debugging e visualização
- ✅ Flexibilidade para lógica complexa
- ✅ Ideal para demonstração e prototipagem
- ✅ Open-source e extensível

**Step Functions seria melhor para**:
- Workflows críticos de produção
- Necessidade de SLA garantido
- Integração profunda com serviços AWS

---

## 🔄 Fluxo Detalhado de Dados

### 1. Geração de Logs

```python
# app.py na EC2
logger.error(f'[{service}] ERROR: {error_msg}')
```

**Saída**: Log enviado para stdout/stderr

### 2. CloudWatch Agent

```bash
# CloudWatch Agent coleta logs
/var/log/messages → CloudWatch Logs
```

**Saída**: Log Group `/aws/ec2/techops-sre-lab-app`

### 3. Metric Filter

```
Pattern: [time, request_id, level = ERROR*, ...]
Metric: ErrorCount +1
```

**Saída**: Métrica `TechOpsLab/Application/ErrorCount`

### 4. CloudWatch Alarm

```
Condição: ErrorCount > 5 em 5 minutos
Ação: Publicar no SNS Topic
```

**Saída**: Mensagem SNS com detalhes do alarme

### 5. Lambda Function

```python
# lambda_function.py
incident = extract_alarm_details(alarm_data)
send_to_n8n(incident)
```

**Saída**: HTTP POST para n8n webhook

### 6. n8n Workflow

```javascript
// Classify Severity
if (errorCount >= threshold * 3) severity = 'CRITICAL'
else if (errorCount >= threshold * 2) severity = 'HIGH'
else severity = 'MEDIUM'

// Save to DynamoDB
dynamodb.putItem(incident)

// Send Alert
console.log('ALERT:', incident)
```

**Saída**: 
- Item no DynamoDB
- Log de alerta
- Response para Lambda

### 7. DynamoDB

```json
{
  "incident_id": "inc-20260118-103045",
  "service_name": "api-gateway",
  "severity": "HIGH",
  "status": "OPEN",
  "created_at": 1737205825
}
```

**Saída**: Dados persistidos e disponíveis para query

### 8. Grafana

```
Query DynamoDB via datasource
→ Aggregate por severity
→ Visualizar em dashboard
```

**Saída**: Dashboards interativos

---

## 🗄️ Modelo de Dados DynamoDB

### Tabela: incidents

#### Primary Key
- **incident_id** (String, HASH): UUID único do incidente

#### Attributes
- **service_name** (String): Nome do serviço afetado
- **severity** (String): CRITICAL | HIGH | MEDIUM | LOW
- **error_count** (Number): Quantidade de erros detectados
- **source** (String): ARN do alarme CloudWatch
- **status** (String): OPEN | INVESTIGATING | RESOLVED
- **created_at** (Number): Timestamp Unix de criação
- **resolved_at** (Number): Timestamp Unix de resolução (null se aberto)
- **error_message** (String): Mensagem de erro original
- **metadata** (Map): Dados adicionais do alarme

#### Global Secondary Indexes

**1. service-time-index**
- Hash Key: service_name
- Range Key: created_at
- Uso: Buscar incidentes por serviço em ordem cronológica

**2. severity-time-index**
- Hash Key: severity
- Range Key: created_at
- Uso: Buscar incidentes críticos recentes

**3. status-time-index**
- Hash Key: status
- Range Key: created_at
- Uso: Buscar incidentes abertos/resolvidos

#### Exemplo de Query

```python
# Buscar incidentes críticos das últimas 24h
response = dynamodb.query(
    TableName='incidents',
    IndexName='severity-time-index',
    KeyConditionExpression='severity = :sev AND created_at > :time',
    ExpressionAttributeValues={
        ':sev': 'CRITICAL',
        ':time': int(time.time()) - 86400
    }
)
```

---

## 🔐 Segurança em Camadas

### 1. Network Security

```
Internet
    ↓
Internet Gateway (Public Subnet)
    ↓
NAT Gateway
    ↓
Private Subnets (App, n8n)
```

**Proteções**:
- App EC2 sem IP público
- n8n em subnet privada (com EIP apenas para webhook)
- Security Groups restritivos

### 2. IAM Least Privilege

**EC2 Role**:
```json
{
  "Effect": "Allow",
  "Action": [
    "logs:PutLogEvents",
    "dynamodb:PutItem",
    "dynamodb:Query"
  ],
  "Resource": "arn:aws:dynamodb:*:*:table/incidents"
}
```

**Lambda Role**:
```json
{
  "Effect": "Allow",
  "Action": [
    "logs:CreateLogStream",
    "ec2:CreateNetworkInterface"
  ]
}
```

### 3. Encryption

- **EBS Volumes**: Encrypted at rest
- **DynamoDB**: Server-side encryption enabled
- **CloudWatch Logs**: Encrypted by default
- **SNS**: Encryption in transit (HTTPS)

### 4. VPC Endpoints

```
EC2 → VPC Endpoint → DynamoDB (sem sair da AWS network)
EC2 → VPC Endpoint → CloudWatch Logs
```

**Benefícios**:
- Tráfego não passa pela internet
- Redução de custos de NAT Gateway
- Maior segurança

---

## 📊 Métricas e KPIs

### Métricas de Aplicação

1. **Error Rate**: Erros por minuto
2. **Warning Rate**: Warnings por minuto
3. **Log Volume**: Total de logs gerados

### Métricas de Incidentes

1. **MTTR** (Mean Time To Resolve): Tempo médio de resolução
2. **MTTD** (Mean Time To Detect): Tempo médio de detecção
3. **Incident Count**: Total de incidentes por período
4. **Severity Distribution**: Distribuição por severidade

### Métricas de Infraestrutura

1. **CPU Utilization**: Uso de CPU das EC2
2. **Memory Usage**: Uso de memória
3. **Disk Usage**: Uso de disco
4. **Network I/O**: Tráfego de rede

### Queries Úteis no CloudWatch Insights

**Top 10 Erros**:
```
fields @timestamp, @message
| filter @message like /ERROR/
| stats count() as error_count by @message
| sort error_count desc
| limit 10
```

**Erros por Serviço**:
```
fields @timestamp, @message
| parse @message /\[(?<service>[^\]]+)\]/
| filter @message like /ERROR/
| stats count() as errors by service
```

---

## 🚀 Escalabilidade

### Horizontal Scaling

**EC2 Auto Scaling**:
```hcl
resource "aws_autoscaling_group" "app" {
  min_size = 2
  max_size = 10
  desired_capacity = 2
  
  target_group_arns = [aws_lb_target_group.app.arn]
}
```

**DynamoDB Auto Scaling**:
```hcl
resource "aws_appautoscaling_target" "dynamodb_table_read" {
  max_capacity       = 100
  min_capacity       = 5
  resource_id        = "table/incidents"
  scalable_dimension = "dynamodb:table:ReadCapacityUnits"
}
```

### Vertical Scaling

**Aumentar capacidade das instâncias**:
```hcl
app_instance_type = "t3.large"      # de t3.small
n8n_instance_type = "t3.xlarge"     # de t3.medium
```

### Caching

**ElastiCache Redis** (futuro):
```
Grafana → Redis Cache → DynamoDB
```

---

## 🔍 Troubleshooting

### Problema: Alarme não dispara

**Checklist**:
1. ✅ Logs estão chegando no CloudWatch?
2. ✅ Metric Filter está funcionando?
3. ✅ Métrica está sendo gerada?
4. ✅ Threshold está correto?
5. ✅ SNS Topic está configurado?

**Debug**:
```bash
# Verificar logs
aws logs tail /aws/ec2/techops-sre-lab-app --follow

# Verificar métrica
aws cloudwatch get-metric-statistics \
  --namespace TechOpsLab/Application \
  --metric-name ErrorCount \
  --start-time 2026-01-18T10:00:00Z \
  --end-time 2026-01-18T11:00:00Z \
  --period 300 \
  --statistics Sum
```

### Problema: Lambda não executa

**Checklist**:
1. ✅ Lambda tem permissão do SNS?
2. ✅ Lambda está em VPC correta?
3. ✅ Security Group permite saída?
4. ✅ n8n está acessível?

**Debug**:
```bash
# Verificar logs da Lambda
aws logs tail /aws/lambda/techops-sre-lab-incident-processor --follow

# Testar manualmente
aws lambda invoke \
  --function-name techops-sre-lab-incident-processor \
  --payload file://test_event.json \
  response.json
```

### Problema: n8n não recebe webhook

**Checklist**:
1. ✅ n8n está rodando?
2. ✅ Workflow está ativo?
3. ✅ URL do webhook está correta?
4. ✅ Security Group permite porta 5678?

**Debug**:
```bash
# SSH na instância n8n
ssh ec2-user@<n8n-ip>

# Verificar container
docker ps
docker logs n8n

# Testar webhook manualmente
curl -X POST http://localhost:5678/webhook/incident \
  -H "Content-Type: application/json" \
  -d @test_payload.json
```

---

## 📈 Roadmap de Melhorias

### Fase 1: Fundação (Atual) ✅
- [x] Infraestrutura básica
- [x] Detecção de incidentes
- [x] Persistência em DynamoDB
- [x] Dashboards Grafana

### Fase 2: Automação Avançada
- [ ] Auto-remediation de incidentes comuns
- [ ] Integração com Slack/PagerDuty
- [ ] Runbooks automatizados
- [ ] Incident response playbooks

### Fase 3: Machine Learning
- [ ] Predição de incidentes
- [ ] Anomaly detection
- [ ] Root cause analysis automática
- [ ] Capacity planning inteligente

### Fase 4: Multi-Region
- [ ] Deploy em múltiplas regiões
- [ ] Failover automático
- [ ] Agregação de dados global
- [ ] Dashboards consolidados

---

## 🎓 Conceitos SRE Aplicados

### 1. Service Level Objectives (SLOs)

```
Availability SLO: 99.9% uptime
Error Rate SLO: < 0.1% de requests
Latency SLO: p95 < 200ms
```

### 2. Error Budgets

```
Monthly Error Budget = (1 - SLO) * Total Requests
Se Error Budget = 0 → Freeze de features
```

### 3. Toil Reduction

**Antes**: Verificação manual de logs
**Depois**: Detecção e alerta automáticos

**Toil Reduzido**: ~80%

### 4. Blameless Postmortems

Template de postmortem incluído em `docs/postmortem_template.md`

### 5. Chaos Engineering

Simulação de falhas:
```bash
# Simular alta carga
sudo /usr/local/bin/trigger-incident

# Simular falha de rede
sudo iptables -A OUTPUT -p tcp --dport 5678 -j DROP
```

---

## 📚 Referências

1. **Site Reliability Engineering** - Google
2. **The DevOps Handbook** - Gene Kim
3. **AWS Well-Architected Framework**
4. **Terraform Best Practices**
5. **n8n Documentation**
6. **Grafana Best Practices**

---

**Última Atualização**: 2026-01-18
**Versão da Arquitetura**: 1.0
