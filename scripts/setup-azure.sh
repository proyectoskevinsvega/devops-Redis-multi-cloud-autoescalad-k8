#!/bin/bash

# Script de configuración automática de Azure para Redis Cluster en AKS
# Autor: DevOps Team
# Versión: 1.0

set -euo pipefail

# Colores para output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Función para logging
log() {
    echo -e "${BLUE}[$(date +'%Y-%m-%d %H:%M:%S')]${NC} $1"
}

success() {
    echo -e "${GREEN}[$(date +'%Y-%m-%d %H:%M:%S')] ✅${NC} $1"
}

warning() {
    echo -e "${YELLOW}[$(date +'%Y-%m-%d %H:%M:%S')] ⚠️${NC} $1"
}

error() {
    echo -e "${RED}[$(date +'%Y-%m-%d %H:%M:%S')] ❌${NC} $1"
}

# Función para verificar si Azure CLI está instalado
check_azure_cli() {
    log "Verificando Azure CLI..."
    
    if ! command -v az &> /dev/null; then
        error "Azure CLI no está instalado. Por favor, instálalo primero:"
        echo "curl -sL https://aka.ms/InstallAzureCLIDeb | sudo bash"
        exit 1
    fi
    
    success "Azure CLI está instalado"
}

# Función para hacer login en Azure
login_azure() {
    log "Iniciando sesión en Azure..."
    
    # Verificar si ya está logueado
    if az account show &> /dev/null; then
        success "Ya estás logueado en Azure"
        return 0
    fi
    
    # Hacer login
    log "Por favor, inicia sesión en Azure..."
    az login
    
    if az account show &> /dev/null; then
        success "Login exitoso en Azure"
    else
        error "Error al hacer login en Azure"
        exit 1
    fi
}

# Función para obtener información de Azure
get_azure_info() {
    log "Obteniendo información de Azure..."
    
    # Obtener subscription ID
    export SUBSCRIPTION_ID=$(az account show --query id -o tsv)
    export TENANT_ID=$(az account show --query tenantId -o tsv)
    export USER_NAME=$(az account show --query user.name -o tsv)
    
    if [ -z "$SUBSCRIPTION_ID" ] || [ -z "$TENANT_ID" ]; then
        error "No se pudo obtener información de Azure"
        exit 1
    fi
    
    success "Información de Azure obtenida:"
    echo "  Subscription ID: $SUBSCRIPTION_ID"
    echo "  Tenant ID: $TENANT_ID"
    echo "  User: $USER_NAME"
}

# Función para verificar permisos
check_permissions() {
    log "Verificando permisos de Azure..."
    
    # Verificar permisos
    local permissions=$(az role assignment list --assignee "$USER_NAME" --query "[].{Role:roleDefinitionName}" --output tsv 2>/dev/null || echo "")
    
    if echo "$permissions" | grep -q "Contributor\|Owner"; then
        success "Permisos suficientes encontrados"
    else
        warning "Permisos insuficientes. Necesitas rol de Contributor o Owner"
        echo "Permisos actuales:"
        echo "$permissions"
        
        read -p "¿Deseas continuar? (y/N): " -n 1 -r
        echo
        if [[ ! $REPLY =~ ^[Yy]$ ]]; then
            exit 1
        fi
    fi
}

# Función para configurar variables de Terraform
setup_terraform_vars() {
    log "Configurando variables de Terraform..."
    
    # Verificar si ya existe terraform.tfvars
    if [ -f "infra/terraform.tfvars" ]; then
        warning "Archivo terraform.tfvars ya existe"
        read -p "¿Deseas sobrescribirlo? (y/N): " -n 1 -r
        echo
        if [[ ! $REPLY =~ ^[Yy]$ ]]; then
            success "Manteniendo configuración existente"
            return 0
        fi
    fi
    
    # Copiar archivo de ejemplo
    cp infra/terraform.tfvars.example infra/terraform.tfvars
    
    # Obtener información del usuario
    echo ""
    log "Configuración de variables:"
    
    # Resource Group
    read -p "Nombre del Resource Group [rg-aks-redis-prod]: " resource_group
    resource_group=${resource_group:-rg-aks-redis-prod}
    
    # Location
    echo "Regiones disponibles:"
    az account list-locations --query "[].{Name:name,DisplayName:displayName}" --output table | head -10
    read -p "Región [West Europe]: " location
    location=${location:-West Europe}
    
    # Cluster Name
    read -p "Nombre del clúster [aks-redis-cluster-prod]: " cluster_name
    cluster_name=${cluster_name:-aks-redis-cluster-prod}
    
    # Node sizes
    echo "Tamaños de VM disponibles:"
    az vm list-sizes --location "$location" --query "[].{Name:name,Cores:numberOfCores,Memory:memoryInMb}" --output table | head -10
    read -p "Tamaño de VM para nodos del sistema [Standard_D2s_v3]: " system_vm_size
    system_vm_size=${system_vm_size:-Standard_D2s_v3}
    
    read -p "Tamaño de VM para nodos de Redis [Standard_D4s_v3]: " redis_vm_size
    redis_vm_size=${redis_vm_size:-Standard_D4s_v3}
    
    # Node counts
    read -p "Número de nodos del sistema [1]: " system_node_count
    system_node_count=${system_node_count:-1}
    
    read -p "Número de nodos de Redis [2]: " redis_node_count
    redis_node_count=${redis_node_count:-2}
    
    # Tags
    read -p "Environment [Production]: " environment
    environment=${environment:-Production}
    
    read -p "Owner [DevOps Team]: " owner
    owner=${owner:-DevOps Team}
    
    # Actualizar archivo terraform.tfvars
    sed -i "s/rg-aks-redis-prod/$resource_group/g" infra/terraform.tfvars
    sed -i "s/West Europe/$location/g" infra/terraform.tfvars
    sed -i "s/aks-redis-cluster-prod/$cluster_name/g" infra/terraform.tfvars
    sed -i "s/Standard_D2s_v3/$system_vm_size/g" infra/terraform.tfvars
    sed -i "s/Standard_D4s_v3/$redis_vm_size/g" infra/terraform.tfvars
    sed -i "s/system_node_count = 1/system_node_count = $system_node_count/g" infra/terraform.tfvars
    sed -i "s/redis_node_count = 2/redis_node_count = $redis_node_count/g" infra/terraform.tfvars
    sed -i "s/Environment = \"Production\"/Environment = \"$environment\"/g" infra/terraform.tfvars
    sed -i "s/Owner = \"DevOps Team\"/Owner = \"$owner\"/g" infra/terraform.tfvars
    
    success "Variables de Terraform configuradas"
}

# Función para configurar variables de entorno
setup_env_vars() {
    log "Configurando variables de entorno..."
    
    # Crear archivo .env
    cat > .env << EOF
# Variables de Azure
export ARM_SUBSCRIPTION_ID="$SUBSCRIPTION_ID"
export ARM_TENANT_ID="$TENANT_ID"
export ARM_USE_CLI="true"

# Variables del proyecto
export RESOURCE_GROUP="$resource_group"
export CLUSTER_NAME="$cluster_name"
export LOCATION="$location"
EOF
    
    success "Variables de entorno configuradas en .env"
    echo "Para cargar las variables: source .env"
}

# Función para verificar configuración
verify_config() {
    log "Verificando configuración..."
    
    # Verificar Azure CLI
    if ! az account show &> /dev/null; then
        error "No estás logueado en Azure"
        exit 1
    fi
    
    # Verificar archivo terraform.tfvars
    if [ ! -f "infra/terraform.tfvars" ]; then
        error "Archivo terraform.tfvars no encontrado"
        exit 1
    fi
    
    # Verificar Terraform
    if ! command -v terraform &> /dev/null; then
        error "Terraform no está instalado"
        exit 1
    fi
    
    success "Configuración verificada correctamente"
}

# Función para mostrar resumen
show_summary() {
    log "📋 Resumen de la configuración:"
    
    echo ""
    echo "🔑 Información de Azure:"
    echo "  Subscription ID: $SUBSCRIPTION_ID"
    echo "  Tenant ID: $TENANT_ID"
    echo "  User: $USER_NAME"
    
    echo ""
    echo "⚙️ Configuración del proyecto:"
    echo "  Resource Group: $resource_group"
    echo "  Cluster Name: $cluster_name"
    echo "  Location: $location"
    echo "  System VM Size: $system_vm_size"
    echo "  Redis VM Size: $redis_vm_size"
    echo "  System Nodes: $system_node_count"
    echo "  Redis Nodes: $redis_node_count"
    
    echo ""
    echo "📁 Archivos creados:"
    echo "  infra/terraform.tfvars - Variables de Terraform"
    echo "  .env - Variables de entorno"
    
    echo ""
    echo "🚀 Próximos pasos:"
    echo "  1. Revisar configuración: cat infra/terraform.tfvars"
    echo "  2. Cargar variables: source .env"
    echo "  3. Desplegar infraestructura: make deploy"
    echo "  4. Verificar despliegue: make verify"
    
    echo ""
    echo "📚 Documentación:"
    echo "  README.md - Información general"
    echo "  AZURE-SETUP.md - Guía de configuración de Azure"
    echo "  DEPLOYMENT.md - Guía de despliegue"
}

# Función principal
main() {
    log "🔧 Configurando Azure para Redis Cluster en AKS..."
    
    check_azure_cli
    login_azure
    get_azure_info
    check_permissions
    setup_terraform_vars
    setup_env_vars
    verify_config
    show_summary
    
    success "🎉 Configuración de Azure completada!"
    log "Ahora puedes ejecutar 'make deploy' para desplegar Redis Cluster"
}

# Ejecutar función principal
main
