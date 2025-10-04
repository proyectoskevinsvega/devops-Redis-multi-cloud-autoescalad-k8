# Guía de Despliegue - Redis Cluster en AKS

Esta guía te llevará paso a paso para desplegar un Redis Cluster completo en Azure Kubernetes Service (AKS) con autoescalado, monitoreo y seguridad.

## 📋 Prerequisitos

### Herramientas Requeridas

1. **Azure CLI** (versión 2.0+)
   ```bash
   # Instalar Azure CLI
   curl -sL https://aka.ms/InstallAzureCLIDeb | sudo bash
   
   # Verificar instalación
   az --version
   ```

2. **Terraform** (versión 1.0+)
   ```bash
   # Instalar Terraform
   wget https://releases.hashicorp.com/terraform/1.6.0/terraform_1.6.0_linux_amd64.zip
   unzip terraform_1.6.0_linux_amd64.zip
   sudo mv terraform /usr/local/bin/
   
   # Verificar instalación
   terraform --version
   ```

3. **kubectl** (versión 1.28+)
   ```bash
   # Instalar kubectl
   curl -LO "https://dl.k8s.io/release/$(curl -L -s https://dl.k8s.io/release/stable.txt)/bin/linux/amd64/kubectl"
   chmod +x kubectl
   sudo mv kubectl /usr/local/bin/
   
   # Verificar instalación
   kubectl version --client
   ```

4. **Helm** (versión 3.0+)
   ```bash
   # Instalar Helm
   curl https://raw.githubusercontent.com/helm/helm/main/scripts/get-helm-3 | bash
   
   # Verificar instalación
   helm version
   ```

### Configuración Inicial

1. **Login en Azure**
   ```bash
   az login
   az account set --subscription "TU-SUBSCRIPTION-ID"
   ```

2. **Configurar variables de entorno**
   ```bash
   export SUBSCRIPTION_ID="tu-subscription-id"
   export RESOURCE_GROUP="rg-aks-redis"
   export LOCATION="West Europe"
   export CLUSTER_NAME="aks-redis-cluster"
   ```

## 🚀 Despliegue Paso a Paso

### Paso 1: Configurar Variables

1. **Copiar archivo de variables**
   ```bash
   cp infra/terraform.tfvars.example infra/terraform.tfvars
   ```

2. **Editar variables según tu entorno**
   ```bash
   nano infra/terraform.tfvars
   ```

   Ejemplo de configuración:
   ```hcl
   resource_group_name = "rg-aks-redis-prod"
   location           = "West Europe"
   cluster_name       = "aks-redis-cluster-prod"
   kubernetes_version = "1.28"
   system_node_vm_size = "Standard_D2s_v3"
   system_node_count   = 1
   redis_node_vm_size = "Standard_D4s_v3"
   redis_node_count   = 2
   
   tags = {
     Environment = "Production"
     Project     = "Redis-Cluster"
     ManagedBy   = "Terraform"
     Owner       = "DevOps Team"
     CostCenter  = "IT-Infrastructure"
   }
   ```

### Paso 2: Desplegar Infraestructura

1. **Ejecutar script de despliegue**
   ```bash
   ./scripts/deploy.sh
   ```

   O ejecutar manualmente:
   ```bash
   # Desplegar infraestructura
   cd infra
   terraform init
   terraform plan
   terraform apply
   
   # Configurar kubectl
   az aks get-credentials --resource-group rg-aks-redis --name aks-redis-cluster
   ```

### Paso 3: Verificar Despliegue

1. **Verificar clúster AKS**
   ```bash
   kubectl cluster-info
   kubectl get nodes
   ```

2. **Verificar despliegue de Redis**
   ```bash
   ./scripts/verify.sh
   ```

3. **Verificar pods de Redis**
   ```bash
   kubectl get pods -n redis
   kubectl get svc -n redis
   kubectl get hpa -n redis
   ```

## 🔧 Configuración Avanzada

### Configuración de Redis

El Redis Cluster se configura con los siguientes parámetros:

- **6 nodos**: 3 masters + 3 replicas
- **Persistencia**: Habilitada con Azure Disk
- **Memoria**: 2GB por nodo
- **CPU**: 1 core por nodo
- **Autoescalado**: HPA configurado para CPU (70%) y memoria (80%)

### Configuración de Seguridad

- **ServiceAccount**: Dedicado para Redis
- **NetworkPolicies**: Restrictivas para acceso interno
- **RBAC**: Roles y permisos específicos
- **Resource Limits**: CPU y memoria limitados

### Configuración de Monitoreo

- **Prometheus**: Métricas de Redis y clúster
- **Grafana**: Dashboards personalizados
- **AlertManager**: Alertas automáticas
- **Azure Monitor**: Integración con Azure

## 📊 Monitoreo y Alertas

### Acceder a Grafana

```bash
# Port-forward a Grafana
kubectl port-forward -n monitoring svc/prometheus-grafana 3000:80

# Acceder en: http://localhost:3000
# Usuario: admin
# Contraseña: admin123
```

### Acceder a Prometheus

```bash
# Port-forward a Prometheus
kubectl port-forward -n monitoring svc/prometheus-server 9090:80

# Acceder en: http://localhost:9090
```

### Dashboards Disponibles

1. **Redis Cluster Overview**
2. **Redis Performance Metrics**
3. **Redis Memory Usage**
4. **Redis Connection Stats**
5. **Redis Slow Log Analysis**

### Alertas Configuradas

- **Redis Down**: Cuando Redis no responde
- **High Memory Usage**: >90% de memoria utilizada
- **High CPU Usage**: >80% de CPU utilizada
- **Slow Log Entries**: >10 entradas en 5 minutos
- **Connection Refused**: Sin clientes conectados
- **Cluster Node Down**: Nodo del clúster caído

## 🔍 Troubleshooting

### Verificar Estado del Clúster

```bash
# Verificar pods
kubectl get pods -n redis

# Verificar servicios
kubectl get svc -n redis

# Verificar HPA
kubectl get hpa -n redis

# Verificar logs
kubectl logs -n redis -l app.kubernetes.io/name=redis
```

### Conectar a Redis

```bash
# Conectar al clúster Redis
kubectl exec -n redis -it deployment/redis-cluster -- redis-cli

# Verificar nodos del clúster
kubectl exec -n redis deployment/redis-cluster -- redis-cli cluster nodes

# Verificar información del clúster
kubectl exec -n redis deployment/redis-cluster -- redis-cli cluster info
```

### Verificar Métricas

```bash
# Ver uso de recursos
kubectl top pods -n redis
kubectl top nodes

# Ver métricas de Redis
kubectl exec -n redis deployment/redis-cluster -- redis-cli info memory
kubectl exec -n redis deployment/redis-cluster -- redis-cli info stats
```

## 🛠️ Mantenimiento

### Actualizar Redis

```bash
# Actualizar con Helm
helm upgrade redis-cluster bitnami/redis \
  --namespace redis \
  --values charts/redis-values.yaml
```

### Escalar Manualmente

```bash
# Escalar pods
kubectl scale deployment redis-cluster --replicas=5 -n redis

# Escalar nodos (usar Azure Portal o Azure CLI)
az aks nodepool scale \
  --resource-group rg-aks-redis \
  --cluster-name aks-redis-cluster \
  --name redis \
  --node-count 5
```

### Backup y Restore

```bash
# Backup de datos
kubectl exec -n redis deployment/redis-cluster -- redis-cli BGSAVE

# Restore desde backup
kubectl exec -n redis deployment/redis-cluster -- redis-cli RESTORE key 0 "data"
```

## 🗑️ Limpieza

### Destruir Infraestructura

```bash
# Destruir con script
./scripts/deploy.sh destroy

# O manualmente
cd infra
terraform destroy
```

### Limpiar Recursos de Kubernetes

```bash
# Eliminar namespace
kubectl delete namespace redis
kubectl delete namespace monitoring
```

## 📞 Soporte

### Logs y Debugging

```bash
# Ver logs de Redis
kubectl logs -n redis -l app.kubernetes.io/name=redis

# Ver logs de métricas
kubectl logs -n redis -l app.kubernetes.io/component=metrics

# Ver eventos
kubectl get events -n redis --sort-by='.lastTimestamp'
```

### Comandos Útiles

```bash
# Ver configuración del clúster
kubectl describe cluster redis-cluster -n redis

# Ver configuración de HPA
kubectl describe hpa redis-hpa -n redis

# Ver configuración de servicios
kubectl describe svc redis-cluster -n redis
```

## 📚 Referencias

- [Documentación de Redis](https://redis.io/documentation)
- [Bitnami Redis Chart](https://github.com/bitnami/charts/tree/main/bitnami/redis)
- [Azure AKS Documentation](https://docs.microsoft.com/en-us/azure/aks/)
- [Prometheus Redis Exporter](https://github.com/oliver006/redis_exporter)
- [Grafana Redis Dashboards](https://grafana.com/grafana/dashboards?search=redis)
