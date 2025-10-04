# Redis Cluster Multi-Cloud (Azure AKS / AWS EKS)

Este proyecto despliega un **Redis Cluster** completamente funcional en **Azure Kubernetes Service (AKS)** y **Amazon Elastic Kubernetes Service (EKS)** con soporte de autoescalado horizontal y vertical, listo para producción.

## 🚀 Características Principales

- **Redis Cluster**: 6 nodos (3 masters + 3 replicas) con alta disponibilidad
- **Autoescalado**: HPA y VPA para escalado automático de pods y recursos
- **Persistencia**: Almacenamiento persistente con Azure Disk
- **Seguridad**: NetworkPolicies, RBAC y gestión de secretos
- **Monitoreo**: Prometheus, Grafana y Azure Monitor integrados
- **Backup**: Backup automático programado con retención
- **Performance**: Configuración optimizada para producción

## 🏗️ Arquitectura Multi-Cloud

```
┌─────────────────────────────────────────────────────────────┐
│                Multi-Cloud Architecture                       │
│  ┌─────────────────┐  ┌─────────────────┐  ┌─────────────┐ │
│  │   Azure AKS  │  │   AWS EKS       │  │   Docker    │ │
│  │   Kubernetes │  │   Kubernetes    │  │   Local     │ │
│  └─────────────────┘  └─────────────────┘  └─────────────┘ │
│           │                     │                   │       │
│  ┌────────▼─────────┐  ┌────────▼─────────┐  ┌────▼─────┐ │
│  │   Redis Cluster  │  │   Redis Cluster  │  │ Redis    │ │
│  │   (3M+3R)        │  │   (3M+3R)        │  │ Cluster │ │
│  └──────────────────┘  └──────────────────┘  └──────────┘ │
│           │                     │                   │       │
│  ┌────────▼─────────┐  ┌────────▼─────────┐  ┌────▼─────┐ │
│  │   Auto Scaling   │  │   Load Balancer  │  │ Monitoring│ │
│  │   (HPA/VPA)      │  │   (Service)      │  │ (Prometheus)│ │
│  └──────────────────┘  └──────────────────┘  └──────────┘ │
└─────────────────────────────────────────────────────────────┘
```

## 📁 Estructura del Proyecto

```
redis/
├── infra/                     # Infraestructura Azure (Terraform)
│   ├── main.tf               # Configuración principal Azure
│   ├── variables.tf          # Variables de configuración Azure
│   ├── outputs.tf            # Outputs de Terraform Azure
│   └── terraform.tfvars.example # Ejemplo de variables Azure
├── terraform/                 # Infraestructura AWS (Terraform)
│   └── aws/                  # Configuración para AWS
│       ├── main.tf           # Configuración principal AWS
│       ├── variables.tf      # Variables de configuración AWS
│       └── outputs.tf        # Outputs de Terraform AWS
├── k8s/                      # Manifiestos de Kubernetes
│   ├── namespace.yaml        # Namespace
│   ├── serviceaccount.yaml   # ServiceAccount y RBAC
│   ├── networkpolicy.yaml    # Network Policy
│   ├── hpa.yaml              # Horizontal Pod Autoscaler
│   ├── vpa.yaml              # Vertical Pod Autoscaler
│   ├── pvc.yaml              # Persistent Volume Claim
│   ├── secret.yaml           # Secretos
│   ├── configmap.yaml        # Configuración
│   ├── deployment.yaml       # Deployment
│   ├── service.yaml          # Servicio
│   ├── ingress.yaml          # Ingress
│   ├── pdb.yaml              # Pod Disruption Budget
│   └── cronjob.yaml          # CronJob para backup
├── charts/                   # Configuración de Helm
│   └── redis-values.yaml     # Valores de Helm
├── scripts/                  # Scripts de automatización
│   ├── deploy.sh             # Script de despliegue
│   ├── verify.sh             # Script de verificación
│   ├── scale.sh              # Script de escalado
│   ├── setup-azure.sh        # Script de configuración de Azure
│   └── install-prerequisites.sh # Script de instalación
├── examples/                 # Ejemplos de aplicaciones
│   ├── nodejs-express/       # Ejemplo con Node.js
│   ├── python-flask/         # Ejemplo con Python
│   ├── java-springboot/      # Ejemplo con Java
│   ├── go-gin/               # Ejemplo con Go
│   └── csharp-dotnet/        # Ejemplo con C#
├── monitoring/               # Configuración de monitoreo
│   ├── prometheus-config.yaml # Configuración de Prometheus
│   └── redis-monitoring.yaml  # Reglas de monitoreo
├── README.md                 # Este archivo
├── DEPLOYMENT.md             # Guía de despliegue
├── CONFIGURACION.md          # Guía de configuración
├── CONEXION-BACKEND.md       # Guía de conexión
├── AZURE-SETUP.md            # Guía de configuración de Azure
└── Makefile                  # Comandos útiles
```

## 🚀 Despliegue Rápido

### Opción 1: Despliegue Automático (Recomendado)
```bash
# 1. Desplegar todo automáticamente
./scripts/deploy.sh deploy

# 2. Verificar el despliegue
./scripts/verify.sh all

# 3. Probar escalado
./scripts/scale.sh test-load
```

### Opción 2: Despliegue Manual
```bash
# 1. Configurar Azure
az login
az account set --subscription "TU-SUBSCRIPTION-ID"

# 2. Configurar variables
cp infra/terraform.tfvars.example infra/terraform.tfvars
# Editar terraform.tfvars con tus valores

# 3. Desplegar infraestructura
cd infra
terraform init
terraform plan
terraform apply
cd ..

# 4. Configurar kubectl
az aks get-credentials --resource-group <RG_NAME> --name <CLUSTER_NAME>

# 5. Desplegar Redis
kubectl apply -f k8s/

# 6. Verificar despliegue
./scripts/verify.sh all
```

### Opción 3: Despliegue con Helm
```bash
# 1. Agregar repositorio de Bitnami
helm repo add bitnami https://charts.bitnami.com/bitnami
helm repo update

# 2. Desplegar Redis con Helm
helm upgrade --install redis bitnami/redis \
  --namespace redis \
  --values charts/redis-values.yaml \
  --wait \
  --timeout=10m

# 3. Verificar despliegue
kubectl get pods -n redis
```

## 🛠️ Configuración

### 1. Variables de Configuración
```bash
# Copiar archivo de ejemplo
cp infra/terraform.tfvars.example infra/terraform.tfvars

# Editar variables
nano infra/terraform.tfvars
```

### 2. Configuración Básica
```hcl
# Configuración básica
project_name = "redis-aks"
environment = "prod"
location = "West Europe"

# Configuración de AKS
kubernetes_version = "1.28"
system_node_count = 2
system_node_size = "Standard_D2s_v3"

# Configuración de Redis
redis_replicas = 3
redis_node_size = "Standard_D4s_v3"
redis_disk_size = 100
redis_storage_size = "20Gi"
```

### 3. Configuración de Autoescalado
```hcl
# HPA para Redis
redis_hpa_enabled = true
redis_hpa_min_replicas = 3
redis_hpa_max_replicas = 6
redis_hpa_cpu_threshold = 70
redis_hpa_memory_threshold = 80

# VPA para Redis
redis_vpa_enabled = true
redis_vpa_update_mode = "Auto"
```

### 4. Configuración de Backup
```hcl
# Backup automático
redis_backup_enabled = true
redis_backup_schedule = "0 2 * * *"
redis_backup_retention = 7
```

## 🔧 Gestión del Redis

### Escalado Manual
```bash
# Escalar hacia arriba
./scripts/scale.sh scale-up 6

# Escalar hacia abajo
./scripts/scale.sh scale-down 3

# Establecer número específico
./scripts/scale.sh set 4
```

### Monitoreo
```bash
# Ver estado del Redis
./scripts/scale.sh status

# Ver estado del HPA
./scripts/scale.sh hpa

# Ver estado del VPA
./scripts/scale.sh vpa

# Monitorear autoescalado
./scripts/scale.sh monitor
```

### Verificación
```bash
# Verificar todo
./scripts/verify.sh all

# Verificar infraestructura
./scripts/verify.sh infrastructure

# Verificar Redis
./scripts/verify.sh redis

# Verificar conexión
./scripts/verify.sh connection

# Verificar performance
./scripts/verify.sh performance

# Verificar backup
./scripts/verify.sh backup
```

## 📊 Monitoreo y Métricas

### 1. Métricas Disponibles
- **CPU**: Uso de CPU del pod
- **Memoria**: Uso de memoria del pod
- **Disco**: Uso de disco del PVC
- **Conexiones**: Número de conexiones activas
- **Comandos**: Comandos por segundo
- **Keys**: Número de claves en memoria
- **Hit Rate**: Tasa de aciertos de caché
- **Replicación**: Estado de la replicación

### 2. Prometheus
```bash
# Verificar métricas
kubectl get pods -n monitoring
kubectl port-forward svc/prometheus 9090:9090 -n monitoring
# Acceder a http://localhost:9090
```

### 3. Grafana
```bash
# Verificar Grafana
kubectl get pods -n monitoring
kubectl port-forward svc/grafana 3000:3000 -n monitoring
# Acceder a http://localhost:3000
```

### 4. Alertas
- **Redis Down**: Redis está caído
- **High CPU**: Alto uso de CPU
- **High Memory**: Alto uso de memoria
- **Connection Errors**: Errores de conexión
- **Slow Commands**: Comandos lentos
- **Memory Usage**: Alto uso de memoria
- **Replication Lag**: Retraso en replicación
- **Disk Space**: Poco espacio en disco

## 🌐 Acceso a Redis

### 1. Port Forward
```bash
# Port forward para acceso local
kubectl port-forward svc/redis-cluster 6379:6379 -n redis
```

### 2. Conexión desde Aplicaciones
```bash
# Obtener credenciales
kubectl get secret redis-secret -n redis -o jsonpath='{.data.redis-password}' | base64 -d

# Conectar con redis-cli
redis-cli -h localhost -p 6379 -a <password>
```

### 3. Conexión desde Pods
```yaml
# En tu aplicación
env:
- name: REDIS_HOST
  value: "redis-cluster.redis.svc.cluster.local"
- name: REDIS_PORT
  value: "6379"
- name: REDIS_PASSWORD
  valueFrom:
    secretKeyRef:
      name: redis-secret
      key: redis-password
```

## 🔄 Autoescalado

### 1. HPA (Horizontal Pod Autoscaler)
- **CPU > 70%**: Escalar hacia arriba
- **Memoria > 80%**: Escalar hacia arriba
- **Conexiones > 100**: Escalar hacia arriba
- **Comandos > 1000/s**: Escalar hacia arriba

### 2. VPA (Vertical Pod Autoscaler)
- **CPU**: Ajustar requests y limits
- **Memoria**: Ajustar requests y limits
- **Modo**: Auto (automático)

### 3. Probar Autoescalado
```bash
# Generar carga para activar escalado
./scripts/scale.sh test-load

# Monitorear escalado en tiempo real
./scripts/scale.sh monitor
```

## 🐳 Ejemplos de Aplicaciones

### 1. Node.js Express
```bash
# Desplegar ejemplo Node.js
cd examples/nodejs-express
kubectl apply -f k8s/

# Probar aplicación
kubectl port-forward svc/redis-nodejs-example 3000:3000 -n redis
curl http://localhost:3000/health
```

### 2. Python Flask
```bash
# Desplegar ejemplo Python
cd examples/python-flask
kubectl apply -f k8s/

# Probar aplicación
kubectl port-forward svc/redis-python-flask 5000:5000 -n redis
curl http://localhost:5000/health
```

### 3. Java Spring Boot
```bash
# Desplegar ejemplo Java
cd examples/java-springboot
kubectl apply -f k8s/

# Probar aplicación
kubectl port-forward svc/redis-java-springboot 8080:8080 -n redis
curl http://localhost:8080/health
```

### 4. Go Gin
```bash
# Desplegar ejemplo Go
cd examples/go-gin
kubectl apply -f k8s/

# Probar aplicación
kubectl port-forward svc/redis-go-gin 8080:8080 -n redis
curl http://localhost:8080/health
```

## 🔒 Seguridad

### 1. Network Policies
- **Ingress**: Solo desde namespaces permitidos
- **Egress**: Solo a servicios necesarios
- **Puerto**: Solo puerto 6379

### 2. RBAC
- **ServiceAccount**: Cuenta de servicio dedicada
- **Roles**: Permisos mínimos necesarios
- **RoleBindings**: Asociación de permisos

### 3. Secretos
- **Contraseñas**: Almacenadas en Kubernetes Secrets
- **Conexiones**: Encriptadas con TLS
- **Backup**: Credenciales seguras

### 4. TLS/SSL
- **Conexiones**: TLS habilitado por defecto
- **Certificados**: Generados automáticamente
- **Validación**: Verificación de certificados

## 📈 Performance

### 1. Configuración Optimizada
- **Max Memory**: 1GB
- **Max Connections**: 100
- **Timeout**: 300 segundos
- **TCP Keepalive**: 60 segundos
- **Slow Log**: 10000 microsegundos

### 2. Monitoreo de Performance
- **Slow Commands**: Comandos > 10ms
- **Connection Pool**: Pool de conexiones
- **Memory Usage**: Uso de memoria
- **Hit Rate**: Tasa de aciertos

### 3. Optimización
- **Índices**: Índices optimizados
- **Consultas**: Consultas optimizadas
- **Configuración**: Parámetros optimizados
- **Hardware**: Recursos adecuados

## 🚨 Troubleshooting

### 1. Verificar Estado del Redis
```bash
# Verificar pods
kubectl get pods -n redis

# Verificar logs
kubectl logs -f deployment/redis-cluster -n redis

# Verificar eventos
kubectl get events -n redis
```

### 2. Verificar Conexión
```bash
# Port forward
kubectl port-forward svc/redis-cluster 6379:6379 -n redis

# Probar conexión
redis-cli -h localhost -p 6379 -a <password>
```

### 3. Verificar Recursos
```bash
# Verificar recursos
kubectl top pods -n redis

# Verificar PVC
kubectl get pvc -n redis

# Verificar HPA
kubectl get hpa -n redis
```

### 4. Verificar Backup
```bash
# Verificar CronJob
kubectl get cronjob -n redis

# Verificar Jobs
kubectl get jobs -n redis

# Verificar logs de backup
kubectl logs -f job/redis-backup-<timestamp> -n redis
```

## 📚 Casos de Uso

### 1. API REST
```bash
# Endpoint básico
curl http://api.yourdomain.com/health

# Con información de Redis
curl http://api.yourdomain.com/stats
```

### 2. Aplicaciones Web
```bash
# Aplicación web
curl http://app.yourdomain.com

# Con caché Redis
curl http://app.yourdomain.com/cache
```

### 3. Microservicios
```bash
# Servicio de caché
curl http://cache.yourdomain.com/health

# Servicio de sesiones
curl http://sessions.yourdomain.com/health
```

## 🔧 Comandos Útiles

### 1. Gestión del Redis
```bash
# Escalar Redis
kubectl scale deployment redis-cluster --replicas=6 -n redis

# Reiniciar Redis
kubectl rollout restart deployment redis-cluster -n redis

# Verificar rollout
kubectl rollout status deployment redis-cluster -n redis
```

### 2. Gestión de Secretos
```bash
# Ver secretos
kubectl get secrets -n redis

# Ver contenido de secreto
kubectl get secret redis-secret -n redis -o yaml

# Actualizar secreto
kubectl create secret generic redis-secret \
  --from-literal=redis-password=newpassword \
  -n redis --dry-run=client -o yaml | kubectl apply -f -
```

### 3. Gestión de PVC
```bash
# Ver PVC
kubectl get pvc -n redis

# Ver detalles de PVC
kubectl describe pvc redis-pvc -n redis

# Expandir PVC
kubectl patch pvc redis-pvc -n redis -p '{"spec":{"resources":{"requests":{"storage":"50Gi"}}}}'
```

### 4. Gestión de HPA
```bash
# Ver HPA
kubectl get hpa -n redis

# Ver detalles de HPA
kubectl describe hpa redis-hpa -n redis

# Actualizar HPA
kubectl patch hpa redis-hpa -n redis -p '{"spec":{"minReplicas":3}}'
```

## 📋 Checklist de Despliegue

### Antes del Despliegue
- [ ] Azure CLI instalado y configurado
- [ ] Terraform instalado
- [ ] kubectl instalado
- [ ] Helm instalado
- [ ] Variables de configuración editadas
- [ ] Cluster AKS creado

### Durante el Despliegue
- [ ] Infraestructura desplegada
- [ ] Cluster AKS configurado
- [ ] Redis desplegado
- [ ] HPA configurado
- [ ] VPA configurado
- [ ] Monitoreo configurado

### Después del Despliegue
- [ ] Redis funcionando
- [ ] Conexión verificada
- [ ] Autoescalado probado
- [ ] Backup funcionando
- [ ] Monitoreo funcionando
- [ ] Alertas configuradas

## 🎯 Ventajas de Redis

### Ventajas de Redis
- ✅ **Performance**: Extremadamente rápido
- ✅ **Simplicidad**: Fácil de usar
- ✅ **Flexibilidad**: Múltiples tipos de datos
- ✅ **Escalabilidad**: Cluster horizontal
- ✅ **Persistencia**: Opciones de persistencia

### Cuándo Usar Redis
- Caché de aplicaciones
- Sesiones de usuario
- Colas de mensajes
- Contadores y métricas
- Aplicaciones en tiempo real

## 📚 Recursos Adicionales

- [Redis Documentation](https://redis.io/documentation)
- [Kubernetes Documentation](https://kubernetes.io/docs/)
- [Terraform Azure Provider](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs)
- [Helm Documentation](https://helm.sh/docs/)
- [Prometheus Documentation](https://prometheus.io/docs/)
- [Grafana Documentation](https://grafana.com/docs/)

---

**¡Tu Redis Cluster está listo para producción en AKS!** 🚀

**Características clave:**
- ✅ Autoescalado automático con HPA y VPA
- ✅ Alta disponibilidad y redundancia
- ✅ Monitoreo completo con Prometheus
- ✅ Backup automático programado
- ✅ Seguridad con Network Policies
- ✅ Performance optimizada para producción

## 🔑 Configuración de Azure

### 1. Obtener Credenciales de Azure

#### **Opción A: Azure CLI (Recomendado)**
```bash
# Instalar Azure CLI
curl -sL https://aka.ms/InstallAzureCLIDeb | sudo bash

# Login en Azure
az login

# Ver tu subscription
az account show

# Configurar subscription por defecto
az account set --subscription "TU-SUBSCRIPTION-ID"
```

#### **Opción B: Service Principal (Para CI/CD)**
```bash
# Crear Service Principal
az ad sp create-for-rbac --name "aks-redis-sp" --role contributor --scopes /subscriptions/TU-SUBSCRIPTION-ID

# Configurar variables de entorno
export ARM_CLIENT_ID="tu-client-id"
export ARM_CLIENT_SECRET="tu-client-secret"
export ARM_SUBSCRIPTION_ID="tu-subscription-id"
export ARM_TENANT_ID="tu-tenant-id"
```

### 2. Variables de Configuración

#### **Archivo: `infra/terraform.tfvars`**
```hcl
# Configuración básica
resource_group_name = "rg-aks-redis-prod"
location           = "West Europe"
cluster_name       = "aks-redis-cluster-prod"

# Versión de Kubernetes
kubernetes_version = "1.28"

# Configuración de nodos del sistema
system_node_vm_size = "Standard_D2s_v3"
system_node_count   = 1

# Configuración de nodos para Redis
redis_node_vm_size = "Standard_D4s_v3"
redis_node_count   = 2

# Tags personalizados
tags = {
  Environment = "Production"
  Project     = "Redis-Cluster"
  ManagedBy   = "Terraform"
  Owner       = "DevOps Team"
  CostCenter  = "IT-Infrastructure"
}

# Configuración de monitoreo
enable_monitoring = true
enable_acr        = true

# Configuración de red
network_plugin = "azure"

# Configuración de autoescalado
enable_auto_scaling = true
max_nodes          = 15
min_nodes         = 1
```

### 3. Configuración Paso a Paso

#### **Paso 1: Configurar Azure CLI**
```bash
# Login en Azure
az login

# Ver subscriptions disponibles
az account list --output table

# Configurar subscription
az account set --subscription "TU-SUBSCRIPTION-ID"

# Verificar configuración
az account show
```

#### **Paso 2: Configurar Variables**
```bash
# Copiar archivo de ejemplo
cp infra/terraform.tfvars.example infra/terraform.tfvars

# Editar variables
nano infra/terraform.tfvars
```

#### **Paso 3: Configurar Permisos**
```bash
# Verificar permisos de Azure
az role assignment list --assignee $(az account show --query user.name -o tsv) --output table

# Si necesitas permisos adicionales
az role assignment create \
  --assignee $(az account show --query user.name -o tsv) \
  --role "Contributor" \
  --scope "/subscriptions/TU-SUBSCRIPTION-ID"
```

### 4. Variables de Entorno (Opcional)

#### **Para CI/CD o automatización:**
```bash
# Configurar variables de entorno
export ARM_SUBSCRIPTION_ID="tu-subscription-id"
export ARM_TENANT_ID="tu-tenant-id"
export ARM_CLIENT_ID="tu-client-id"
export ARM_CLIENT_SECRET="tu-client-secret"

# O usar Azure CLI
export ARM_USE_CLI="true"
```

### 5. Verificar Configuración

#### **Verificar Azure CLI:**
```bash
# Verificar login
az account show

# Verificar permisos
az provider list --query "[?registrationState=='Registered'].{Provider:namespace,State:registrationState}" --output table
```

#### **Verificar Terraform:**
```bash
# Inicializar Terraform
cd infra
terraform init

# Verificar configuración
terraform validate

# Ver plan
terraform plan
```

## 🔗 Conexión de Backend

### **Información de Conexión a Redis**
- **Host**: `redis-cluster.redis.svc.cluster.local`
- **Puerto**: `6379`
- **Modo**: Cluster
- **Autenticación**: Sin contraseña (configuración por defecto)

### **Ejemplos de Conexión**
```bash
# Ver ejemplos completos
ls examples/

# Desplegar aplicaciones de ejemplo
./scripts/deploy-examples.sh all
```

### **Lenguajes Soportados**
- **Node.js/Express**: Ejemplo completo con ioredis
- **Python/Flask**: Ejemplo completo con redis-py-cluster
- **Java/Spring Boot**: Ejemplo completo con Spring Data Redis
- **Go/Gin**: Ejemplo completo con go-redis/redis
- **C#/.NET**: Ejemplo completo con StackExchange.Redis

### **Configuración de Conexión**
```javascript
// Node.js
const Redis = require('ioredis');
const redis = new Redis.Cluster([
  { host: 'redis-cluster.redis.svc.cluster.local', port: 6379 }
]);
```

```python
# Python
from rediscluster import RedisCluster
redis = RedisCluster(startup_nodes=[{
    "host": "redis-cluster.redis.svc.cluster.local", "port": "6379"
}])
```

```go
// Go
import "github.com/go-redis/redis/v8"

rdb := redis.NewClusterClient(&redis.ClusterOptions{
    Addrs: []string{"redis-cluster.redis.svc.cluster.local:6379"},
})
```

## 📈 Monitoreo

El proyecto incluye:
- Métricas de Redis con Prometheus
- Dashboards de Azure Monitor
- Alertas automáticas
- Logs centralizados

## 🛡️ Seguridad

- ServiceAccount dedicado para Redis
- NetworkPolicies restrictivas
- Resource Limits y Requests
- Secrets management con Azure Key Vault
