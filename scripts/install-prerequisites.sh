#!/bin/bash

# Script de instalación de prerequisitos para Redis Cluster en AKS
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

# Función para verificar si un comando existe
command_exists() {
    command -v "$1" >/dev/null 2>&1
}

# Función para instalar Azure CLI
install_azure_cli() {
    log "Instalando Azure CLI..."
    
    if command_exists az; then
        success "Azure CLI ya está instalado"
        return 0
    fi
    
    # Instalar Azure CLI
    curl -sL https://aka.ms/InstallAzureCLIDeb | sudo bash
    
    if command_exists az; then
        success "Azure CLI instalado correctamente"
    else
        error "Error al instalar Azure CLI"
        exit 1
    fi
}

# Función para instalar Terraform
install_terraform() {
    log "Instalando Terraform..."
    
    if command_exists terraform; then
        success "Terraform ya está instalado"
        return 0
    fi
    
    # Instalar Terraform
    wget -O- https://apt.releases.hashicorp.com/gpg | sudo gpg --dearmor -o /usr/share/keyrings/hashicorp-archive-keyring.gpg
    echo "deb [signed-by=/usr/share/keyrings/hashicorp-archive-keyring.gpg] https://apt.releases.hashicorp.com $(lsb_release -cs) main" | sudo tee /etc/apt/sources.list.d/hashicorp.list
    sudo apt update && sudo apt install terraform
    
    if command_exists terraform; then
        success "Terraform instalado correctamente"
    else
        error "Error al instalar Terraform"
        exit 1
    fi
}

# Función para instalar kubectl
install_kubectl() {
    log "Instalando kubectl..."
    
    if command_exists kubectl; then
        success "kubectl ya está instalado"
        return 0
    fi
    
    # Instalar kubectl
    curl -LO "https://dl.k8s.io/release/$(curl -L -s https://dl.k8s.io/release/stable.txt)/bin/linux/amd64/kubectl"
    chmod +x kubectl
    sudo mv kubectl /usr/local/bin/
    
    if command_exists kubectl; then
        success "kubectl instalado correctamente"
    else
        error "Error al instalar kubectl"
        exit 1
    fi
}

# Función para instalar Helm
install_helm() {
    log "Instalando Helm..."
    
    if command_exists helm; then
        success "Helm ya está instalado"
        return 0
    fi
    
    # Instalar Helm
    curl https://raw.githubusercontent.com/helm/helm/main/scripts/get-helm-3 | bash
    
    if command_exists helm; then
        success "Helm instalado correctamente"
    else
        error "Error al instalar Helm"
        exit 1
    fi
}

# Función para instalar jq
install_jq() {
    log "Instalando jq..."
    
    if command_exists jq; then
        success "jq ya está instalado"
        return 0
    fi
    
    # Instalar jq
    sudo apt update && sudo apt install -y jq
    
    if command_exists jq; then
        success "jq instalado correctamente"
    else
        error "Error al instalar jq"
        exit 1
    fi
}

# Función para instalar curl
install_curl() {
    log "Verificando curl..."
    
    if command_exists curl; then
        success "curl ya está instalado"
        return 0
    fi
    
    # Instalar curl
    sudo apt update && sudo apt install -y curl
    
    if command_exists curl; then
        success "curl instalado correctamente"
    else
        error "Error al instalar curl"
        exit 1
    fi
}

# Función para instalar wget
install_wget() {
    log "Verificando wget..."
    
    if command_exists wget; then
        success "wget ya está instalado"
        return 0
    fi
    
    # Instalar wget
    sudo apt update && sudo apt install -y wget
    
    if command_exists wget; then
        success "wget instalado correctamente"
    else
        error "Error al instalar wget"
        exit 1
    fi
}

# Función para instalar git
install_git() {
    log "Verificando git..."
    
    if command_exists git; then
        success "git ya está instalado"
        return 0
    fi
    
    # Instalar git
    sudo apt update && sudo apt install -y git
    
    if command_exists git; then
        success "git instalado correctamente"
    else
        error "Error al instalar git"
        exit 1
    fi
}

# Función para verificar sistema operativo
check_os() {
    log "Verificando sistema operativo..."
    
    if [[ "$OSTYPE" == "linux-gnu"* ]]; then
        success "Sistema operativo compatible: Linux"
    elif [[ "$OSTYPE" == "darwin"* ]]; then
        success "Sistema operativo compatible: macOS"
    else
        error "Sistema operativo no compatible: $OSTYPE"
        exit 1
    fi
}

# Función para verificar permisos
check_permissions() {
    log "Verificando permisos..."
    
    if [[ $EUID -eq 0 ]]; then
        warning "Ejecutando como root. Se recomienda usar un usuario no root."
    fi
    
    # Verificar si puede ejecutar sudo
    if sudo -n true 2>/dev/null; then
        success "Permisos de sudo disponibles"
    else
        warning "Permisos de sudo no disponibles. Algunas instalaciones pueden fallar."
    fi
}

# Función para verificar conectividad
check_connectivity() {
    log "Verificando conectividad a internet..."
    
    if ping -c 1 google.com &> /dev/null; then
        success "Conectividad a internet disponible"
    else
        error "Sin conectividad a internet. Verifica tu conexión."
        exit 1
    fi
}

# Función para mostrar resumen
show_summary() {
    log "📋 Resumen de la instalación:"
    
    echo ""
    echo "🔧 Herramientas instaladas:"
    echo "  Azure CLI: $(command_exists az && echo "✅ Instalado" || echo "❌ No instalado")"
    echo "  Terraform: $(command_exists terraform && echo "✅ Instalado" || echo "❌ No instalado")"
    echo "  kubectl: $(command_exists kubectl && echo "✅ Instalado" || echo "❌ No instalado")"
    echo "  Helm: $(command_exists helm && echo "✅ Instalado" || echo "❌ No instalado")"
    echo "  jq: $(command_exists jq && echo "✅ Instalado" || echo "❌ No instalado")"
    echo "  curl: $(command_exists curl && echo "✅ Instalado" || echo "❌ No instalado")"
    echo "  wget: $(command_exists wget && echo "✅ Instalado" || echo "❌ No instalado")"
    echo "  git: $(command_exists git && echo "✅ Instalado" || echo "❌ No instalado")"
    
    echo ""
    echo "🚀 Próximos pasos:"
    echo "  1. Configurar variables: make config"
    echo "  2. Desplegar infraestructura: make deploy"
    echo "  3. Verificar despliegue: make verify"
    echo ""
    echo "📚 Documentación:"
    echo "  README.md - Información general"
    echo "  DEPLOYMENT.md - Guía de despliegue"
    echo "  make help - Comandos disponibles"
}

# Función principal
main() {
    log "🚀 Instalando prerequisitos para Redis Cluster en AKS..."
    
    check_os
    check_permissions
    check_connectivity
    
    install_curl
    install_wget
    install_git
    install_jq
    install_azure_cli
    install_terraform
    install_kubectl
    install_helm
    
    show_summary
    
    success "🎉 Instalación de prerequisitos completada!"
    log "Ahora puedes ejecutar 'make deploy' para desplegar Redis Cluster"
}

# Ejecutar función principal
main
