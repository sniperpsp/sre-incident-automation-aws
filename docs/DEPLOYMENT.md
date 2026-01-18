# Guia de Deployment - Passo a Passo

## 📋 Pré-requisitos

### 1. Ferramentas Necessárias

```bash
# Terraform
terraform --version  # >= 1.6.0

# AWS CLI
aws --version  # >= 2.0

# Git
git --version
```

### 2. Configuração AWS

```bash
# Configure AWS CLI
aws configure

# Verifique credenciais
aws sts get-caller-identity
```

### 3. Criar Par de Chaves EC2

```bash
# Via AWS CLI
aws ec2 create-key-pair \
  --key-name techops-lab-key \
  --query 'KeyMaterial' \
  --output text > techops-lab-key.pem

chmod 400 techops-lab-key.pem

# Ou via Console AWS:
# EC2 → Key Pairs → Create Key Pair
```

---

## 🚀 Deployment

### Passo 1: Clone e Preparação

```bash
# Clone o repositório (ou navegue até o diretório)
cd e:\AjudasIA\ambienteLinkein

# Verifique a estrutura
tree terraform/
```

### Passo 2: Configurar Variáveis

```bash
# Edite terraform.tfvars
cd terraform
notepad terraform.tfvars
```

**Variáveis obrigatórias**:
```hcl
key_name = "techops-lab-key"  # Nome do seu par de chaves
aws_region = "us-east-1"      # Sua região preferida
```

**Variáveis opcionais**:
```hcl
# Ajuste conforme necessário
alarm_threshold = 5
grafana_admin_password = "SuaSenhaSegura123!"
```

### Passo 3: Inicializar Terraform

```bash
terraform init
```

**Saída esperada**:
```
Initializing modules...
Initializing the backend...
Initializing provider plugins...
Terraform has been successfully initialized!
```

### Passo 4: Validar Configuração

```bash
terraform validate
```

**Saída esperada**:
```
Success! The configuration is valid.
```

### Passo 5: Planejar Deployment

```bash
terraform plan -out=tfplan
```

**Revise**:
- Número de recursos a criar (~40-50)
- Custos estimados
- Configurações de segurança

### Passo 6: Aplicar Infraestrutura

```bash
terraform apply tfplan
```

**Confirmação**:
```
Do you want to perform these actions?
  Terraform will perform the actions described above.
  Only 'yes' will be accepted to approve.

  Enter a value: yes
```

⏱️ **Tempo estimado**: 10-15 minutos

### Passo 7: Salvar Outputs

```bash
# Salvar outputs importantes
terraform output > outputs.txt

# Ou visualizar específicos
terraform output grafana_url
terraform output n8n_url
```

---

## ✅ Verificação Pós-Deploy

### 1. Verificar Instâncias EC2

```bash
# Listar instâncias
aws ec2 describe-instances \
  --filters "Name=tag:Project,Values=techops-sre-lab" \
  --query 'Reservations[*].Instances[*].[InstanceId,State.Name,Tags[?Key==`Name`].Value|[0]]' \
  --output table
```

**Esperado**: 3 instâncias em estado "running"

### 2. Verificar CloudWatch

```bash
# Verificar log group
aws logs describe-log-groups \
  --log-group-name-prefix "/aws/ec2/techops-sre-lab"

# Verificar alarmes
aws cloudwatch describe-alarms \
  --alarm-name-prefix "techops-sre-lab"
```

### 3. Verificar DynamoDB

```bash
# Descrever tabela
aws dynamodb describe-table \
  --table-name incidents

# Verificar se está ativa
aws dynamodb describe-table \
  --table-name incidents \
  --query 'Table.TableStatus'
```

### 4. Verificar Lambda

```bash
# Listar funções
aws lambda list-functions \
  --query 'Functions[?contains(FunctionName, `techops-sre-lab`)].[FunctionName,Runtime,State]' \
  --output table

# Testar função
aws lambda invoke \
  --function-name techops-sre-lab-incident-processor \
  --payload '{"test": true}' \
  response.json
```

### 5. Acessar Serviços

```bash
# Obter URLs
GRAFANA_URL=$(terraform output -raw grafana_url)
N8N_URL=$(terraform output -raw n8n_url)

echo "Grafana: $GRAFANA_URL"
echo "n8n: $N8N_URL"
```

**Acesse via browser**:
- Grafana: http://<ip>:3000 (admin / TechOps2026!)
- n8n: http://<ip>:5678 (admin / TechOps2026!)

---

## 🧪 Testes Iniciais

### Teste 1: Verificar Logs da Aplicação

```bash
# Obter IP privado da instância app
APP_IP=$(terraform output -json | jq -r '.app_private_ip.value')

# SSH via bastion (ou Session Manager)
aws ssm start-session --target <instance-id>

# Verificar serviço
sudo systemctl status log-generator

# Ver logs em tempo real
sudo journalctl -u log-generator -f
```

### Teste 2: Disparar Incidente Manual

```bash
# Na instância app
sudo /usr/local/bin/trigger-incident

# Aguarde 5-10 minutos e verifique:
# 1. CloudWatch Alarm deve disparar
# 2. Lambda deve executar
# 3. n8n deve processar
# 4. DynamoDB deve ter novo item
```

### Teste 3: Verificar CloudWatch Logs

```bash
# Tail dos logs
aws logs tail /aws/ec2/techops-sre-lab-app --follow

# Buscar erros
aws logs filter-log-events \
  --log-group-name /aws/ec2/techops-sre-lab-app \
  --filter-pattern "ERROR"
```

### Teste 4: Verificar Métricas

```bash
# Obter métricas de erro
aws cloudwatch get-metric-statistics \
  --namespace TechOpsLab/Application \
  --metric-name ErrorCount \
  --start-time $(date -u -d '1 hour ago' +%Y-%m-%dT%H:%M:%S) \
  --end-time $(date -u +%Y-%m-%dT%H:%M:%S) \
  --period 300 \
  --statistics Sum
```

### Teste 5: Verificar DynamoDB

```bash
# Scan da tabela
aws dynamodb scan \
  --table-name incidents \
  --max-items 5

# Query por severidade
aws dynamodb query \
  --table-name incidents \
  --index-name severity-time-index \
  --key-condition-expression "severity = :sev" \
  --expression-attribute-values '{":sev":{"S":"HIGH"}}'
```

### Teste 6: Verificar n8n Executions

1. Acesse n8n UI
2. Vá em "Executions"
3. Verifique execuções do workflow "Incident Orchestration"
4. Clique em uma execução para ver detalhes

### Teste 7: Verificar Grafana Dashboards

1. Acesse Grafana
2. Vá em Dashboards → "Incidents Overview"
3. Verifique se dados estão sendo exibidos
4. Ajuste time range se necessário

---

## 🔧 Troubleshooting

### Problema: Terraform apply falha

**Erro comum**: "Error creating EC2 instance: InvalidKeyPair.NotFound"

**Solução**:
```bash
# Verificar se key pair existe
aws ec2 describe-key-pairs --key-names techops-lab-key

# Se não existir, criar
aws ec2 create-key-pair --key-name techops-lab-key
```

### Problema: Instâncias não iniciam

**Verificar**:
```bash
# Status das instâncias
aws ec2 describe-instance-status \
  --instance-ids <instance-id>

# System log
aws ec2 get-console-output \
  --instance-id <instance-id>
```

### Problema: CloudWatch Agent não envia logs

**SSH na instância**:
```bash
# Verificar status do agent
sudo systemctl status amazon-cloudwatch-agent

# Verificar configuração
cat /opt/aws/amazon-cloudwatch-agent/etc/config.json

# Reiniciar agent
sudo systemctl restart amazon-cloudwatch-agent
```

### Problema: Lambda não consegue acessar n8n

**Verificar**:
```bash
# Security groups
aws ec2 describe-security-groups \
  --filters "Name=tag:Project,Values=techops-sre-lab"

# Route tables
aws ec2 describe-route-tables \
  --filters "Name=tag:Project,Values=techops-sre-lab"

# VPC endpoints
aws ec2 describe-vpc-endpoints
```

### Problema: n8n não inicia

**SSH na instância n8n**:
```bash
# Verificar Docker
sudo systemctl status docker

# Verificar container
docker ps -a
docker logs n8n

# Reiniciar
cd /opt/n8n
docker-compose restart
```

### Problema: Grafana não conecta ao DynamoDB

**Verificar**:
```bash
# IAM role da instância
aws iam get-instance-profile \
  --instance-profile-name techops-sre-lab-ec2-profile

# Testar acesso ao DynamoDB
aws dynamodb list-tables
```

---

## 🔄 Atualizações

### Atualizar Código da Aplicação

```bash
# SSH na instância app
ssh -i techops-lab-key.pem ec2-user@<app-ip>

# Editar aplicação
sudo nano /opt/log-generator/app.py

# Reiniciar serviço
sudo systemctl restart log-generator
```

### Atualizar Lambda

```bash
# Modificar código
cd lambda/incident_processor
nano lambda_function.py

# Rebuild
./build.sh

# Aplicar via Terraform
cd ../../terraform
terraform apply -target=module.lambda
```

### Atualizar Workflow n8n

1. Acesse n8n UI
2. Edite workflow "Incident Orchestration"
3. Salve alterações
4. Workflow é atualizado automaticamente

### Atualizar Dashboard Grafana

1. Acesse Grafana
2. Edite dashboard
3. Salve alterações
4. Ou exporte JSON e atualize em `grafana/dashboards/`

---

## 📊 Monitoramento Contínuo

### Métricas a Acompanhar

**Diariamente**:
- [ ] Total de incidentes
- [ ] Incidentes críticos
- [ ] MTTR médio
- [ ] Taxa de erro da aplicação

**Semanalmente**:
- [ ] Custos AWS
- [ ] Utilização de recursos
- [ ] Performance do DynamoDB
- [ ] Logs de erro da Lambda

**Mensalmente**:
- [ ] Revisão de segurança
- [ ] Otimização de custos
- [ ] Análise de tendências
- [ ] Planejamento de capacidade

### Alertas Recomendados

```bash
# Criar alerta de custo
aws budgets create-budget \
  --account-id <account-id> \
  --budget file://budget.json

# Criar alerta de Lambda errors
aws cloudwatch put-metric-alarm \
  --alarm-name lambda-errors \
  --alarm-description "Lambda function errors" \
  --metric-name Errors \
  --namespace AWS/Lambda \
  --statistic Sum \
  --period 300 \
  --threshold 5 \
  --comparison-operator GreaterThanThreshold
```

---

## 🧹 Manutenção

### Backup

```bash
# Backup DynamoDB (on-demand)
aws dynamodb create-backup \
  --table-name incidents \
  --backup-name incidents-backup-$(date +%Y%m%d)

# Backup configurações Terraform
tar -czf terraform-backup-$(date +%Y%m%d).tar.gz terraform/

# Backup workflows n8n
# SSH na instância n8n
tar -czf n8n-backup-$(date +%Y%m%d).tar.gz /opt/n8n/data
```

### Limpeza de Logs Antigos

```bash
# Configurar retenção (já configurado via Terraform)
aws logs put-retention-policy \
  --log-group-name /aws/ec2/techops-sre-lab-app \
  --retention-in-days 7
```

### Atualização de Segurança

```bash
# SSH em cada instância
ssh -i techops-lab-key.pem ec2-user@<instance-ip>

# Atualizar sistema
sudo dnf update -y

# Reiniciar se necessário
sudo reboot
```

---

## 🗑️ Destruição da Infraestrutura

### Antes de Destruir

```bash
# Backup de dados importantes
aws dynamodb create-backup \
  --table-name incidents \
  --backup-name final-backup

# Exportar dashboards Grafana
# Exportar workflows n8n
```

### Destruir Recursos

```bash
cd terraform

# Preview do que será destruído
terraform plan -destroy

# Destruir
terraform destroy

# Confirmar
# Enter a value: yes
```

⏱️ **Tempo estimado**: 5-10 minutos

### Limpeza Manual (se necessário)

```bash
# Verificar recursos órfãos
aws ec2 describe-instances --filters "Name=tag:Project,Values=techops-sre-lab"
aws dynamodb list-tables
aws lambda list-functions

# Deletar manualmente se necessário
```

---

## 📞 Suporte

### Logs Úteis

```bash
# Terraform
terraform.log

# CloudWatch
/aws/ec2/techops-sre-lab-app
/aws/lambda/techops-sre-lab-incident-processor

# EC2 System Logs
aws ec2 get-console-output --instance-id <id>
```

### Comandos de Debug

```bash
# Verificar conectividade
aws ec2 describe-network-interfaces \
  --filters "Name=tag:Project,Values=techops-sre-lab"

# Verificar IAM
aws iam get-role --role-name techops-sre-lab-ec2-role

# Verificar SNS
aws sns list-subscriptions
```

---

**Última Atualização**: 2026-01-18
**Versão**: 1.0
