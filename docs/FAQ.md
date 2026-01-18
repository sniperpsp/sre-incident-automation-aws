# FAQ - Perguntas Frequentes

## 📋 Geral

### O que é este projeto?
Uma plataforma completa de gerenciamento de incidentes e observabilidade, implementada com Terraform na AWS. Simula um ambiente corporativo real de TechOps/SRE.

### Qual o nível de complexidade?
**Nível Sênior**. O projeto demonstra competências avançadas em IaC, arquitetura cloud, automação e observabilidade.

### Quanto tempo leva para implementar?
- **Deploy inicial**: 10-15 minutos
- **Configuração completa**: 1-2 horas
- **Customização**: Variável conforme necessidade

### Qual o custo mensal?
Aproximadamente **$124/mês** na região us-east-1, incluindo:
- EC2 instances: ~$60
- NAT Gateway: ~$32
- DynamoDB: ~$5
- CloudWatch: ~$8
- Outros: ~$19

---

## 🏗️ Arquitetura

### Por que usar EC2 ao invés de containers (ECS/Fargate)?
**Resposta**: Para este lab, EC2 oferece:
- Controle total sobre configuração
- Facilidade de debug (SSH direto)
- Menor complexidade operacional
- Custos mais previsíveis

Para produção em escala, ECS/Fargate seria mais apropriado.

### Por que DynamoDB ao invés de RDS?
**Resposta**: DynamoDB é ideal para este caso porque:
- Serverless (sem gerenciamento de servidor)
- Escalabilidade automática
- Baixa latência consistente
- Pay-per-request (ideal para workloads variáveis)
- Integração nativa com Lambda e AWS SDK

RDS seria melhor para queries SQL complexas com joins.

### Por que Lambda ao invés de processar direto no EC2?
**Resposta**: Lambda oferece:
- Serverless (sem gerenciamento)
- Escala automaticamente
- Pay-per-invocation (mais econômico)
- Integração nativa com CloudWatch Alarms
- Isolamento de responsabilidades

### Por que n8n ao invés de Step Functions?
**Resposta**: n8n é melhor para:
- Prototipagem rápida
- Interface visual intuitiva
- Fácil debugging
- Demonstração de conceitos
- Open-source e extensível

Step Functions seria melhor para workflows críticos de produção com SLA garantido.

---

## 🚀 Deployment

### Preciso ter conhecimento prévio de Terraform?
**Recomendado**: Conhecimento básico de Terraform ajuda, mas o código está bem documentado e pode ser usado como aprendizado.

### Posso usar outra região AWS?
**Sim**: Edite `terraform.tfvars` e altere `aws_region`. Algumas AMIs podem variar por região.

### Como criar o par de chaves EC2?
```bash
aws ec2 create-key-pair \
  --key-name techops-lab-key \
  --query 'KeyMaterial' \
  --output text > techops-lab-key.pem

chmod 400 techops-lab-key.pem
```

### O que fazer se o Terraform apply falhar?
1. Leia a mensagem de erro
2. Verifique se as credenciais AWS estão corretas
3. Confirme que o par de chaves existe
4. Verifique limites de serviço da conta AWS
5. Consulte `docs/DEPLOYMENT.md` seção Troubleshooting

### Posso fazer deploy em múltiplas regiões?
**Sim**, mas requer modificações:
- Criar múltiplos providers Terraform
- Ajustar módulos para multi-region
- Configurar replicação de DynamoDB
- Implementar Route53 para DNS global

---

## 🔧 Configuração

### Como alterar o threshold de alarmes?
Edite `terraform.tfvars`:
```hcl
alarm_threshold = 10  # Altere de 5 para 10
```

Depois execute:
```bash
terraform apply
```

### Como adicionar mais serviços monitorados?
1. Edite `terraform/scripts/app_userdata.sh`
2. Adicione novos serviços na lista `SERVICES`
3. Recrie a instância ou atualize o código manualmente

### Como customizar dashboards Grafana?
**Opção 1**: Via UI
1. Acesse Grafana
2. Edite dashboard
3. Salve

**Opção 2**: Via código
1. Edite `terraform/scripts/grafana_userdata.sh`
2. Modifique JSON dos dashboards
3. Recrie a instância

### Como adicionar novos workflows n8n?
1. Acesse n8n UI
2. Crie novo workflow
3. Configure nodes
4. Ative workflow
5. (Opcional) Exporte JSON e versione

---

## 🔐 Segurança

### As senhas padrão são seguras?
**NÃO**. As senhas `TechOps2026!` são apenas para demonstração. 

**Para produção**:
1. Altere todas as senhas
2. Use AWS Secrets Manager
3. Implemente MFA
4. Restrinja IPs permitidos

### Como restringir acesso SSH?
Edite `terraform.tfvars`:
```hcl
allowed_ssh_cidr = ["SEU.IP.AQUI/32"]
```

### Como habilitar HTTPS?
**Opção 1**: Application Load Balancer + ACM
```hcl
# Adicionar módulo ALB
# Configurar certificado ACM
# Atualizar security groups
```

**Opção 2**: Nginx reverse proxy com Let's Encrypt
```bash
# SSH na instância
# Instalar certbot
# Configurar Nginx
```

### Os dados estão criptografados?
**Sim**:
- EBS volumes: Encrypted at rest
- DynamoDB: Server-side encryption
- CloudWatch Logs: Encrypted by default
- Tráfego AWS: HTTPS/TLS

---

## 🧪 Testes

### Como testar sem disparar alarmes reais?
1. Aumente o threshold temporariamente
2. Use ambiente de teste separado
3. Desabilite alarmes durante testes
4. Use mock data

### Como simular um incidente?
**Opção 1**: Script automático
```bash
ssh ec2-user@<app-ip>
sudo /usr/local/bin/trigger-incident
```

**Opção 2**: Manual via CloudWatch
```bash
aws cloudwatch put-metric-data \
  --namespace TechOpsLab/Application \
  --metric-name ErrorCount \
  --value 10
```

### Como verificar se tudo está funcionando?
Execute o checklist em `docs/DEPLOYMENT.md` seção "Verificação Pós-Deploy".

---

## 💰 Custos

### Como reduzir custos?
1. **Use t3.micro** ao invés de t3.small/medium
2. **Destrua quando não usar**: `terraform destroy`
3. **Use Reserved Instances** para 40% de desconto
4. **Remova NAT Gateway** (use VPC endpoints apenas)
5. **Reduza retenção de logs** para 1 dia

### Há custos ocultos?
**Possíveis custos adicionais**:
- Data transfer (se muito tráfego)
- CloudWatch Logs (se muito volume)
- DynamoDB (se muitas operações)
- Elastic IPs não associados

**Dica**: Configure AWS Budgets para alertas de custo.

### Posso usar Free Tier?
**Parcialmente**:
- EC2 t2.micro (750h/mês) - Sim
- Lambda (1M requests) - Sim
- DynamoDB (25GB) - Sim
- CloudWatch Logs (5GB) - Sim

**Mas**:
- NAT Gateway - NÃO (sempre pago)
- t3.small/medium - NÃO (fora do Free Tier)

---

## 🔄 Manutenção

### Como fazer backup?
**DynamoDB**:
```bash
aws dynamodb create-backup \
  --table-name incidents \
  --backup-name incidents-backup-$(date +%Y%m%d)
```

**Terraform State**:
```bash
terraform state pull > terraform.tfstate.backup
```

**Configurações**:
```bash
tar -czf backup-$(date +%Y%m%d).tar.gz terraform/ lambda/ docs/
```

### Como atualizar a aplicação?
**Opção 1**: SSH e editar
```bash
ssh ec2-user@<ip>
sudo nano /opt/log-generator/app.py
sudo systemctl restart log-generator
```

**Opção 2**: User data e recriar
1. Edite `terraform/scripts/app_userdata.sh`
2. Execute `terraform taint module.compute.aws_instance.app`
3. Execute `terraform apply`

### Como monitorar a saúde do sistema?
1. **CloudWatch Dashboard**: Métricas em tempo real
2. **Grafana**: Dashboards customizados
3. **CloudWatch Alarms**: Alertas automáticos
4. **AWS Health Dashboard**: Status de serviços AWS

---

## 🐛 Troubleshooting

### CloudWatch Agent não está enviando logs
**Verificar**:
```bash
sudo systemctl status amazon-cloudwatch-agent
sudo cat /opt/aws/amazon-cloudwatch-agent/logs/amazon-cloudwatch-agent.log
```

**Solução**:
```bash
sudo systemctl restart amazon-cloudwatch-agent
```

### Lambda não consegue acessar n8n
**Verificar**:
1. Security group da Lambda permite saída
2. Security group do n8n permite entrada na porta 5678
3. n8n está rodando: `docker ps`
4. Route table está correta

### DynamoDB não recebe dados
**Verificar**:
1. IAM role do n8n tem permissão DynamoDB
2. Workflow n8n está ativo
3. Configuração do node DynamoDB está correta
4. Verificar logs do n8n: `docker logs n8n`

### Grafana não conecta ao DynamoDB
**Verificar**:
1. Plugin DynamoDB instalado
2. IAM role da instância tem permissão
3. Datasource configurado corretamente
4. Região AWS está correta

### Alarme não dispara
**Verificar**:
1. Métrica está sendo gerada
2. Threshold está correto
3. SNS topic está configurado
4. Lambda tem permissão do SNS

**Debug**:
```bash
# Verificar métrica
aws cloudwatch get-metric-statistics \
  --namespace TechOpsLab/Application \
  --metric-name ErrorCount \
  --start-time $(date -u -d '1 hour ago' +%Y-%m-%dT%H:%M:%S) \
  --end-time $(date -u +%Y-%m-%dT%H:%M:%S) \
  --period 300 \
  --statistics Sum
```

---

## 📚 Aprendizado

### Quais habilidades vou desenvolver?
- Terraform (IaC)
- AWS (Cloud Architecture)
- Python (Lambda, Scripts)
- Bash (User Data, Automation)
- Docker (Containers)
- n8n (Workflow Automation)
- Grafana (Visualization)
- DevOps/SRE Practices

### Onde posso aprender mais?
**Terraform**:
- [Terraform Tutorials](https://learn.hashicorp.com/terraform)
- [Terraform AWS Provider Docs](https://registry.terraform.io/providers/hashicorp/aws/latest/docs)

**AWS**:
- [AWS Training](https://aws.amazon.com/training/)
- [AWS Well-Architected](https://aws.amazon.com/architecture/well-architected/)

**SRE**:
- [Google SRE Book](https://sre.google/sre-book/table-of-contents/)
- [Site Reliability Workbook](https://sre.google/workbook/table-of-contents/)

### Este projeto é suficiente para uma entrevista?
**Sim**, este projeto demonstra:
- Competência técnica de nível sênior
- Conhecimento de boas práticas
- Capacidade de implementação end-to-end
- Documentação profissional

**Dicas para entrevista**:
1. Conheça bem a arquitetura
2. Explique decisões técnicas
3. Demonstre o funcionamento
4. Discuta melhorias possíveis
5. Mostre código limpo e documentado

---

## 🔄 Extensões

### Como adicionar integração com Slack?
1. Crie Slack App e webhook
2. Adicione node Slack no n8n workflow
3. Configure webhook URL
4. Teste envio de mensagem

### Como implementar auto-remediation?
1. Crie Lambda function de remediation
2. Configure n8n para chamar Lambda
3. Implemente lógica de correção
4. Adicione verificação pós-remediation

### Como adicionar mais dashboards?
1. Crie JSON do dashboard
2. Adicione em `grafana_userdata.sh`
3. Ou crie via UI e exporte

### Como escalar para produção?
1. **Auto Scaling**: Adicionar ASG para EC2
2. **Load Balancer**: ALB para distribuição
3. **Multi-AZ**: Deploy em múltiplas AZs
4. **Backup**: Automatizar backups
5. **Monitoring**: Adicionar mais alarmes
6. **Security**: Implementar WAF, GuardDuty
7. **CI/CD**: GitHub Actions ou CodePipeline

---

## 🎯 Casos de Uso Avançados

### Como usar para múltiplas aplicações?
1. Modifique `app_userdata.sh` para aceitar parâmetros
2. Crie múltiplas instâncias EC2
3. Use tags para identificar serviços
4. Ajuste metric filters por serviço

### Como integrar com sistema de tickets?
1. Adicione node HTTP no n8n
2. Configure API do sistema de tickets (Jira, ServiceNow)
3. Crie ticket automaticamente para incidentes críticos
4. Atualize ticket quando resolvido

### Como implementar SLO/SLI tracking?
1. Defina SLOs (ex: 99.9% uptime)
2. Calcule error budget
3. Crie métricas customizadas
4. Dashboard de SLO no Grafana
5. Alerta quando error budget < 10%

---

## 📞 Suporte

### Onde reportar bugs?
Este é um projeto educacional. Para bugs:
1. Revise documentação
2. Verifique logs
3. Consulte seção Troubleshooting
4. Ajuste conforme necessário

### Como contribuir?
1. Fork o projeto
2. Faça melhorias
3. Documente mudanças
4. Compartilhe aprendizados

### Onde encontrar ajuda?
- **Documentação**: `docs/` directory
- **AWS Support**: AWS Console
- **Terraform**: HashiCorp forums
- **n8n**: n8n Community
- **Grafana**: Grafana Community

---

## ✅ Checklist Rápido

### Antes do Deploy
- [ ] AWS CLI configurado
- [ ] Terraform instalado
- [ ] Par de chaves EC2 criado
- [ ] Variáveis ajustadas em `terraform.tfvars`
- [ ] Documentação lida

### Durante o Deploy
- [ ] `terraform init` executado
- [ ] `terraform validate` passou
- [ ] `terraform plan` revisado
- [ ] `terraform apply` confirmado
- [ ] Outputs salvos

### Após o Deploy
- [ ] EC2 instances running
- [ ] CloudWatch recebendo logs
- [ ] Alarmes configurados
- [ ] Lambda funcionando
- [ ] n8n acessível
- [ ] Grafana acessível
- [ ] DynamoDB criado

### Testes
- [ ] Incidente manual disparado
- [ ] Alarme acionado
- [ ] Lambda executou
- [ ] n8n processou
- [ ] DynamoDB recebeu dados
- [ ] Grafana exibindo dados

### Produção
- [ ] Senhas alteradas
- [ ] IPs restritos
- [ ] Backups configurados
- [ ] Monitoramento ativo
- [ ] Documentação atualizada

---

**Última Atualização**: 2026-01-18
**Versão**: 1.0.0
