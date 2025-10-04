# 🔑 Guía de Configuración de Azure

Esta guía te ayudará a configurar todas las credenciales y variables necesarias para desplegar Redis Cluster en AKS.

## 📋 Prerequisitos

### 1. Cuenta de Azure
- Suscripción activa de Azure
- Permisos de **Contributor** o **Owner** en la suscripción
- Acceso a crear recursos en Azure

### 2. Herramientas Requeridas
- Azure CLI
- Terraform
- kubectl
- Helm

## 🚀 Configuración Paso a Paso

### Paso 1: Obtener Información de Azure

#### **1.1. Obtener Subscription ID**
```bash
# Login en Azure
az login

# Ver tu subscription ID
az account show --query id -o tsv

# O ver todas las subscriptions
az account list --output table
```

#### **1.2. Obtener Tenant ID**
```bash
# Ver tu tenant ID
az account show --query tenantId -o tsv
```

#### **1.3. Obtener información del usuario**
```bash
# Ver información del usuario actual
az account show --query user.name -o tsv
```

### Paso 2: Configurar Azure CLI

#### **2.1. Login en Azure**
```bash
# Login interactivo (recomendado)
az login

# Login con device code (para servidores)
az login --use-device-code

# Verificar login
az account show
```

#### **2.2. Configurar subscription por defecto**
```bash
# Ver subscriptions disponibles
az account list --output table

# Configurar subscription por defecto
az account set --subscription "TU-SUBSCRIPTION-ID"

# Verificar configuración
az account show
```

### Paso 3: Configurar Variables de Terraform

#### **3.1. Crear archivo de variables**
```bash
# Copiar archivo de ejemplo
cp infra/terraform.tfvars.example infra/terraform.tfvars

# Editar variables
nano infra/terraform.tfvars
```

#### **3.2. Configurar variables básicas**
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

### Paso 4: Configurar Permisos

#### **4.1. Verificar permisos actuales**
```bash
# Ver roles asignados
az role assignment list --assignee $(az account show --query user.name -o tsv) --output table

# Ver permisos específicos
az role assignment list --assignee $(az account show --query user.name -o tsv) --query "[].{Role:roleDefinitionName,Scope:scope}" --output table
```

#### **4.2. Asignar permisos necesarios**
```bash
# Asignar rol de Contributor (si no lo tienes)
az role assignment create \
  --assignee $(az account show --query user.name -o tsv) \
  --role "Contributor" \
  --scope "/subscriptions/TU-SUBSCRIPTION-ID"

# Asignar rol de User Access Administrator (para RBAC)
az role assignment create \
  --assignee $(az account show --query user.name -o tsv) \
  --role "User Access Administrator" \
  --scope "/subscriptions/TU-SUBSCRIPTION-ID"
```

### Paso 5: Configurar Service Principal (Opcional)

#### **5.1. Crear Service Principal**
```bash
# Crear Service Principal
az ad sp create-for-rbac \
  --name "aks-redis-sp" \
  --role contributor \
  --scopes /subscriptions/TU-SUBSCRIPTION-ID \
  --output json
```

#### **5.2. Configurar variables de entorno**
```bash
# Configurar variables de entorno
export ARM_CLIENT_ID="tu-client-id"
export ARM_CLIENT_SECRET="tu-client-secret"
export ARM_SUBSCRIPTION_ID="tu-subscription-id"
export ARM_TENANT_ID="tu-tenant-id"

# O usar Azure CLI
export ARM_USE_CLI="true"
```

### Paso 6: Verificar Configuración

#### **6.1. Verificar Azure CLI**
```bash
# Verificar login
az account show

# Verificar permisos
az provider list --query "[?registrationState=='Registered'].{Provider:namespace,State:registrationState}" --output table

# Verificar recursos disponibles
az resource list --query "[].{Name:name,Type:type,Location:location}" --output table
```

#### **6.2. Verificar Terraform**
```bash
# Inicializar Terraform
cd infra
terraform init

# Verificar configuración
terraform validate

# Ver plan
terraform plan
```

## 🔧 Configuración Avanzada

### Variables de Entorno

#### **Para desarrollo local:**
```bash
# Configurar variables de entorno
export ARM_SUBSCRIPTION_ID="tu-subscription-id"
export ARM_TENANT_ID="tu-tenant-id"
export ARM_USE_CLI="true"

# O usar Service Principal
export ARM_CLIENT_ID="tu-client-id"
export ARM_CLIENT_SECRET="tu-client-secret"
```

#### **Para CI/CD:**
```bash
# Configurar variables en GitHub Actions
ARM_SUBSCRIPTION_ID: ${{ secrets.ARM_SUBSCRIPTION_ID }}
ARM_TENANT_ID: ${{ secrets.ARM_TENANT_ID }}
ARM_CLIENT_ID: ${{ secrets.ARM_CLIENT_ID }}
ARM_CLIENT_SECRET: ${{ secrets.ARM_CLIENT_SECRET }}
```

### Configuración de Red

#### **Regiones disponibles:**
```bash
# Ver regiones disponibles
az account list-locations --query "[].{Name:name,DisplayName:displayName}" --output table

# Regiones recomendadas para Redis:
# - West Europe
# - East US
# - West US 2
# - Southeast Asia
```

#### **Tamaños de VM disponibles:**
```bash
# Ver tamaños de VM disponibles
az vm list-sizes --location "West Europe" --query "[].{Name:name,Cores:numberOfCores,Memory:memoryInMb}" --output table

# Tamaños recomendados para Redis:
# - Standard_D2s_v3 (2 vCPU, 8 GB RAM)
# - Standard_D4s_v3 (4 vCPU, 16 GB RAM)
# - Standard_D8s_v3 (8 vCPU, 32 GB RAM)
```

## 🚨 Troubleshooting

### Problemas Comunes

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

#### **3. Error de tenant**
```bash
# Verificar tenant
az account show --query tenantId -o tsv

# Login con tenant específico
az login --tenant "TU-TENANT-ID"
```

#### **4. Error de recursos**
```bash
# Verificar recursos disponibles
az resource list --query "[].{Name:name,Type:type,Location:location}" --output table

# Verificar cuotas
az vm list-usage --location "West Europe" --output table
```

## 📚 Referencias

- [Azure CLI Documentation](https://docs.microsoft.com/en-us/cli/azure/)
- [Terraform Azure Provider](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs)
- [Azure AKS Documentation](https://docs.microsoft.com/en-us/azure/aks/)
- [Azure RBAC Documentation](https://docs.microsoft.com/en-us/azure/role-based-access-control/)

## 🆘 Soporte

Si tienes problemas con la configuración:

1. **Verificar logs de Azure CLI:**
   ```bash
   az account show --debug
   ```

2. **Verificar logs de Terraform:**
   ```bash
   terraform plan -debug
   ```

3. **Verificar permisos:**
   ```bash
   az role assignment list --assignee $(az account show --query user.name -o tsv) --output table
   ```

4. **Contactar soporte:**
   - Azure Support: https://azure.microsoft.com/en-us/support/
   - Terraform Community: https://discuss.hashicorp.com/
