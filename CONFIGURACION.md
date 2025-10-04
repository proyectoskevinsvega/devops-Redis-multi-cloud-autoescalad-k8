# 🔧 Guía Completa de Configuración

Esta guía te explica paso a paso cómo configurar todas las variables y credenciales necesarias para desplegar Redis Cluster en AKS.

## 📋 Resumen de Archivos de Configuración

### 1. **Archivo Principal: `infra/terraform.tfvars`**
Este es el archivo más importante donde configuras todas las variables de tu entorno.

```bash
# Crear archivo de configuración
cp infra/terraform.tfvars.example infra/terraform.tfvars

# Editar con tus valores
nano infra/terraform.tfvars
```

### 2. **Variables de Entorno: `.env`**
Archivo con variables de entorno para automatización.

```bash
# Se crea automáticamente con setup-azure.sh
source .env
```

### 3. **Configuración de Azure: Azure CLI**
Credenciales y configuración de Azure.

```bash
# Login en Azure
az login

# Configurar subscription
az account set --subscription "TU-SUBSCRIPTION-ID"
```

## 🔑 Configuración de Azure

### **Paso 1: Obtener Credenciales de Azure**

#### **Opción A: Azure CLI (Recomendado)**
```bash
# 1. Instalar Azure CLI
curl -sL https://aka.ms/InstallAzureCLIDeb | sudo bash

# 2. Login en Azure
az login

# 3. Ver tu subscription
az account show

# 4. Configurar subscription por defecto
az account set --subscription "TU-SUBSCRIPTION-ID"
```

#### **Opción B: Service Principal (Para CI/CD)**
```bash
# 1. Crear Service Principal
az ad sp create-for-rbac --name "aks-redis-sp" --role contributor --scopes /subscriptions/TU-SUBSCRIPTION-ID

# 2. Configurar variables de entorno
export ARM_CLIENT_ID="tu-client-id"
export ARM_CLIENT_SECRET="tu-client-secret"
export ARM_SUBSCRIPTION_ID="tu-subscription-id"
export ARM_TENANT_ID="tu-tenant-id"
```

### **Paso 2: Obtener Información Necesaria**

```bash
# Obtener Subscription ID
az account show --query id -o tsv

# Obtener Tenant ID
az account show --query tenantId -o tsv

# Obtener nombre de usuario
az account show --query user.name -o tsv
```

## ⚙️ Variables de Configuración

### **Variables Obligatorias en `infra/terraform.tfvars`**

```hcl
# =============================================================================
# CONFIGURACIÓN BÁSICA - OBLIGATORIO
# =============================================================================

# Nombre del Resource Group (debe ser único en tu suscripción)
resource_group_name = "rg-aks-redis-prod"

# Región de Azure (recomendadas: "West Europe", "East US", "West US 2")
location = "West Europe"

# Nombre del clúster AKS (debe ser único en tu suscripción)
cluster_name = "aks-redis-cluster-prod"

# Versión de Kubernetes (1.27, 1.28, 1.29)
kubernetes_version = "1.28"
```

### **Variables de Nodos**

```hcl
# =============================================================================
# CONFIGURACIÓN DE NODOS
# =============================================================================

# Nodos del sistema
system_node_vm_size = "Standard_D2s_v3"  # 2 vCPU, 8 GB RAM
system_node_count = 1

# Nodos para Redis
redis_node_vm_size = "Standard_D4s_v3"  # 4 vCPU, 16 GB RAM
redis_node_count = 2
```

### **Variables de Tags**

```hcl
# =============================================================================
# CONFIGURACIÓN DE TAGS
# =============================================================================

tags = {
  Environment = "Production"
  Project     = "Redis-Cluster"
  ManagedBy   = "Terraform"
  Owner       = "DevOps Team"
  CostCenter  = "IT-Infrastructure"
  CreatedBy   = "DevOps Team"
  CreatedDate = "2024-01-01"
}
```

### **Variables de Monitoreo**

```hcl
# =============================================================================
# CONFIGURACIÓN DE MONITOREO
# =============================================================================

# Habilitar Azure Monitor y Application Insights
enable_monitoring = true

# Habilitar Azure Container Registry
enable_acr = true
```

### **Variables de Autoescalado**

```hcl
# =============================================================================
# CONFIGURACIÓN DE AUTOESCALADO
# =============================================================================

# Habilitar autoescalado del clúster
enable_auto_scaling = true

# Número máximo de nodos en el clúster
max_nodes = 15

# Número mínimo de nodos en el clúster
min_nodes = 1
```

## 🚀 Configuración Automática

### **Opción 1: Script Automático (Recomendado)**
```bash
# Ejecutar script de configuración automática
./scripts/setup-azure.sh
```

Este script te guiará paso a paso para:
- ✅ Verificar Azure CLI
- ✅ Hacer login en Azure
- ✅ Obtener información de Azure
- ✅ Verificar permisos
- ✅ Configurar variables de Terraform
- ✅ Crear archivo .env
- ✅ Verificar configuración

### **Opción 2: Configuración Manual**
```bash
# 1. Copiar archivo de ejemplo
cp infra/terraform.tfvars.example infra/terraform.tfvars

# 2. Editar variables
nano infra/terraform.tfvars

# 3. Configurar variables de entorno
export ARM_SUBSCRIPTION_ID="tu-subscription-id"
export ARM_TENANT_ID="tu-tenant-id"
export ARM_USE_CLI="true"
```

### **Opción 3: Usando Makefile**
```bash
# Configurar Azure automáticamente
make setup-azure

# O configurar variables manualmente
make config
```

## 📊 Tamaños de VM Recomendados

### **Para Nodos del Sistema**
- **Standard_D2s_v3**: 2 vCPU, 8 GB RAM (Desarrollo)
- **Standard_D4s_v3**: 4 vCPU, 16 GB RAM (Producción)
- **Standard_D8s_v3**: 8 vCPU, 32 GB RAM (Alta disponibilidad)

### **Para Nodos de Redis**
- **Standard_D4s_v3**: 4 vCPU, 16 GB RAM (Desarrollo)
- **Standard_D8s_v3**: 8 vCPU, 32 GB RAM (Producción)
- **Standard_D16s_v3**: 16 vCPU, 64 GB RAM (Alta carga)

## 🌍 Regiones Recomendadas

### **Regiones Principales**
- **West Europe**: Europa (Recomendada)
- **East US**: Este de Estados Unidos
- **West US 2**: Oeste de Estados Unidos
- **Southeast Asia**: Asia Pacífico

### **Verificar Regiones Disponibles**
```bash
# Ver todas las regiones
az account list-locations --query "[].{Name:name,DisplayName:displayName}" --output table

# Ver tamaños de VM por región
az vm list-sizes --location "West Europe" --query "[].{Name:name,Cores:numberOfCores,Memory:memoryInMb}" --output table
```

## 🔐 Configuración de Permisos

### **Permisos Necesarios**
- **Contributor**: Para crear y gestionar recursos
- **User Access Administrator**: Para configurar RBAC

### **Verificar Permisos**
```bash
# Ver permisos actuales
az role assignment list --assignee $(az account show --query user.name -o tsv) --output table

# Asignar permisos si es necesario
az role assignment create \
  --assignee $(az account show --query user.name -o tsv) \
  --role "Contributor" \
  --scope "/subscriptions/TU-SUBSCRIPTION-ID"
```

## 🚨 Troubleshooting

### **Problemas Comunes**

#### **1. Error de permisos**
```bash
# Verificar permisos
az role assignment list --assignee $(az account show --query user.name -o tsv) --output table

# Asignar permisos necesarios
az role assignment create \
  --assignee $(az account show --query user.name -o tsv) \
  --role "Contributor" \
  --scope "/subscriptions/TU-SUBSCRIPTION-ID"
```

#### **2. Error de subscription**
```bash
# Verificar subscription
az account show

# Cambiar subscription
az account set --subscription "TU-SUBSCRIPTION-ID"
```

#### **3. Error de recursos**
```bash
# Verificar recursos disponibles
az resource list --query "[].{Name:name,Type:type,Location:location}" --output table

# Verificar cuotas
az vm list-usage --location "West Europe" --output table
```

## 📚 Archivos de Configuración

### **Estructura de Archivos**
```
├── infra/
│   ├── terraform.tfvars.example  # Archivo de ejemplo
│   └── terraform.tfvars          # Tu configuración (NO commitear)
├── scripts/
│   └── setup-azure.sh            # Script de configuración automática
├── .env                          # Variables de entorno (NO commitear)
└── .gitignore                    # Archivos a ignorar
```

### **Archivos a NO Commitear**
- `infra/terraform.tfvars` - Contiene tus variables específicas
- `.env` - Contiene credenciales de Azure
- `*.tfstate` - Estado de Terraform
- `.terraform/` - Directorio de Terraform

## 🎯 Próximos Pasos

### **Después de Configurar**
1. **Verificar configuración**: `make verify-config`
2. **Desplegar infraestructura**: `make deploy`
3. **Verificar despliegue**: `make verify`
4. **Acceder a monitoreo**: `make monitor`

### **Comandos Útiles**
```bash
# Ver configuración actual
cat infra/terraform.tfvars

# Ver variables de entorno
cat .env

# Verificar Azure
az account show

# Verificar Terraform
cd infra && terraform validate
```

## 📞 Soporte

### **Si tienes problemas:**
1. **Verificar logs**: `az account show --debug`
2. **Verificar Terraform**: `terraform plan -debug`
3. **Verificar permisos**: `az role assignment list --assignee $(az account show --query user.name -o tsv) --output table`
4. **Revisar documentación**: `README.md`, `AZURE-SETUP.md`, `DEPLOYMENT.md`
