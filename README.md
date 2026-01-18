# TechOps/SRE Lab - Incident Management Platform

## 📋 Visão Geral

Este projeto implementa uma plataforma completa de gerenciamento de incidentes e observabilidade, simulando um ambiente corporativo real de TechOps/SRE. A infraestrutura é totalmente provisionada via Terraform na AWS.

## 🏗️ Arquitetura

### Componentes Principais

1. **Aplicação de Logs (EC2)**: Gera logs simulados (INFO, WARNING, ERROR)
2. **CloudWatch**: Coleta logs, cria métricas e dispara alarmes
3. **Lambda**: Processa eventos de alarmes e envia para n8n
4. **n8n (EC2)**: Orquestra o fluxo de incidentes e persiste no DynamoDB
5. **DynamoDB**: Armazena histórico de incidentes
6. **Grafana (EC2)**: Dashboards de análise e visualização

### Fluxo de Dados

```
App EC2 → CloudWatch Logs → Metric Filter → Alarm → SNS → Lambda → n8n → DynamoDB → Grafana
```

## 🚀 Deploy

### Pré-requisitos

- AWS CLI configurado
- Terraform >= 1.6.0
- Par de chaves EC2 criado na AWS
- Permissões IAM adequadas

### Passos de Instalação

1. **Clone o repositório**
```bash
cd terraform
```

2. **Configure as variáveis**
Edite `terraform.tfvars` e ajuste:
- `key_name`: Nome do seu par de chaves EC2
- `aws_region`: Região AWS desejada
- Outras configurações conforme necessário

3. **Inicialize o Terraform**
```bash
terraform init
```

4. **Valide a configuração**
```bash
terraform validate
terraform plan
```

5. **Aplique a infraestrutura**
```bash
terraform apply
```

⏱️ **Tempo estimado**: 10-15 minutos

## 📊 Acesso aos Serviços

Após o deploy, use `terraform output` para obter as URLs de acesso:

### Grafana
- **URL**: `http://<grafana_public_ip>:3000`
- **Usuário**: `admin`
- **Senha**: `TechOps2026!`

### n8n
- **URL**: `http://<n8n_public_ip>:5678`
- **Usuário**: `admin`
- **Senha**: `TechOps2026!`

### CloudWatch Dashboard
Acesse via AWS Console → CloudWatch → Dashboards → `techops-sre-lab-monitoring-dashboard`

## 🧪 Testando o Sistema

### 1. Verificar Logs da Aplicação

SSH na instância da aplicação:
```bash
ssh -i your-key.pem ec2-user@<app_private_ip>
sudo journalctl -u log-generator -f
```

### 2. Disparar Incidente Manual

Na instância da aplicação:
```bash
sudo /usr/local/bin/trigger-incident
```

Isso gerará 15 erros em sequência, ultrapassando o threshold do alarme.

### 3. Verificar CloudWatch

1. Acesse CloudWatch Logs → `/aws/ec2/techops-sre-lab-app`
2. Verifique métricas em CloudWatch → Metrics → `TechOpsLab/Application`
3. Veja alarmes em CloudWatch → Alarms

### 4. Verificar n8n

1. Acesse n8n UI
2. Vá em "Executions" para ver o histórico de execuções
3. Verifique o workflow "Incident Orchestration"

### 5. Verificar DynamoDB

```bash
aws dynamodb scan --table-name incidents --max-items 10
```

### 6. Visualizar no Grafana

1. Acesse Grafana
2. Vá em Dashboards → "Incidents Overview"
3. Visualize métricas de incidentes

## 📁 Estrutura do Projeto

```
techops-sre-lab/
├── terraform/
│   ├── main.tf                    # Orquestração principal
│   ├── variables.tf               # Variáveis globais
│   ├── outputs.tf                 # Outputs
│   ├── terraform.tfvars           # Valores das variáveis
│   ├── modules/
│   │   ├── networking/            # VPC, Subnets, SGs
│   │   ├── compute/               # EC2 instances
│   │   ├── database/              # DynamoDB
│   │   ├── lambda/                # Lambda functions
│   │   └── monitoring/            # CloudWatch
│   └── scripts/
│       ├── app_userdata.sh        # Setup da aplicação
│       ├── n8n_userdata.sh        # Setup do n8n
│       └── grafana_userdata.sh    # Setup do Grafana
├── lambda/
│   └── incident_processor/
│       ├── lambda_function.py     # Código Lambda
│       └── requirements.txt       # Dependências
└── README.md
```

## 🔧 Configurações Avançadas

### Ajustar Threshold de Alarmes

Edite `terraform.tfvars`:
```hcl
alarm_threshold = 10  # Número de erros antes de disparar alarme
alarm_period    = 300 # Período de avaliação em segundos
```

### Modificar Retenção de Logs

Em `modules/monitoring/main.tf`:
```hcl
retention_in_days = 30  # Altere conforme necessário
```

### Escalar Instâncias

Em `terraform.tfvars`:
```hcl
app_instance_type     = "t3.medium"
n8n_instance_type     = "t3.large"
grafana_instance_type = "t3.medium"
```

## 📈 Dashboards Grafana

### 1. Incidents Overview
- Total de incidentes (24h)
- Incidentes por severidade
- Open vs Resolved
- Timeline de incidentes
- Incidentes por serviço
- Incidentes críticos recentes

### 2. Service Health
- Taxa de erro por serviço
- MTTR (Mean Time To Resolve) por serviço
- Contagem de incidentes por serviço

## 🔐 Segurança

### Recomendações para Produção

1. **Restringir acesso SSH**:
   - Altere `allowed_ssh_cidr` para seu IP específico
   
2. **Usar secrets manager**:
   - Armazene senhas no AWS Secrets Manager
   - Remova senhas hardcoded dos scripts

3. **Habilitar MFA**:
   - Configure MFA para Grafana e n8n

4. **VPN/Bastion Host**:
   - Use VPN ou bastion host para acesso às instâncias privadas

5. **Encryption**:
   - Todos os volumes EBS já estão criptografados
   - DynamoDB usa encryption at rest

6. **IAM Least Privilege**:
   - Revise e restrinja políticas IAM conforme necessário

## 💰 Custos Estimados

Estimativa mensal (us-east-1):

| Recurso | Tipo | Custo Estimado |
|---------|------|----------------|
| EC2 (App) | t3.small | ~$15/mês |
| EC2 (n8n) | t3.medium | ~$30/mês |
| EC2 (Grafana) | t3.small | ~$15/mês |
| NAT Gateway | - | ~$32/mês |
| DynamoDB | On-demand | ~$5/mês |
| CloudWatch | Logs + Metrics | ~$10/mês |
| Lambda | - | ~$1/mês |
| **Total** | | **~$108/mês** |

💡 **Dica**: Para reduzir custos em ambiente de testes, destrua a infraestrutura quando não estiver em uso:
```bash
terraform destroy
```

## 🧹 Limpeza

Para destruir toda a infraestrutura:

```bash
cd terraform
terraform destroy
```

⚠️ **Atenção**: Isso removerá TODOS os recursos, incluindo dados no DynamoDB.

## 📚 Recursos Adicionais

### Documentação

- [Terraform AWS Provider](https://registry.terraform.io/providers/hashicorp/aws/latest/docs)
- [n8n Documentation](https://docs.n8n.io/)
- [Grafana Documentation](https://grafana.com/docs/)
- [AWS CloudWatch](https://docs.aws.amazon.com/cloudwatch/)

### Melhorias Futuras

- [ ] Implementar auto-scaling para EC2
- [ ] Adicionar Application Load Balancer
- [ ] Configurar Route53 para DNS
- [ ] Implementar CI/CD com GitHub Actions
- [ ] Adicionar testes automatizados
- [ ] Configurar backup automático do DynamoDB
- [ ] Implementar alertas via Slack/PagerDuty
- [ ] Adicionar autenticação OAuth para Grafana
- [ ] Implementar log aggregation com ELK stack

## 🤝 Contribuindo

Este é um projeto de laboratório educacional. Sinta-se livre para:
- Reportar bugs
- Sugerir melhorias
- Fazer fork e customizar

## 📝 Licença

Este projeto é fornecido "como está" para fins educacionais.

## 👨‍💻 Autor

Desenvolvido como projeto de demonstração de competências em:
- DevOps/SRE
- Infrastructure as Code (Terraform)
- AWS Cloud Architecture
- Observability & Monitoring
- Incident Management

---

**Status do Projeto**: ✅ Produção-Ready (com ajustes de segurança)

**Última Atualização**: Janeiro 2026
