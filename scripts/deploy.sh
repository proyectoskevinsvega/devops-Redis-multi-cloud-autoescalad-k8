#!/bin/bash

# Script de despliegue automatizado para Redis Cluster en AKS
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

# Función para verificar prerequisitos
check_prerequisites() {
    log "Verificando prerequisitos..."
    
    # Verificar Azure CLI
    if ! command -v az &> /dev/null; then
        error "Azure CLI no está instalado. Por favor, instálalo desde: https://docs.microsoft.com/en-us/cli/azure/install-azure-cli"
        exit 1
    fi
    
    # Verificar Terraform
    if ! command -v terraform &> /dev/null; then
        error "Terraform no está instalado. Por favor, instálalo desde: https://www.terraform.io/downloads"
        exit 1
    fi
    
    # Verificar kubectl
    if ! command -v kubectl &> /dev/null; then
        error "kubectl no está instalado. Por favor, instálalo desde: https://kubernetes.io/docs/tasks/tools/"
        exit 1
    fi
    
    # Verificar Helm
    if ! command -v helm &> /dev/null; then
        error "Helm no está instalado. Por favor, instálalo desde: https://helm.sh/docs/intro/install/"
        exit 1
    fi
    
    # Verificar login de Azure
    if ! az account show &> /dev/null; then
        error "No estás logueado en Azure CLI. Ejecuta: az login"
        exit 1
    fi
    
    success "Todos los prerequisitos están instalados"
}

# Función para configurar variables
setup_variables() {
    log "Configurando variables de entorno..."
    
    # Cargar variables desde terraform.tfvars si existe
    if [ -f "infra/terraform.tfvars" ]; then
        source <(grep -v '^#' infra/terraform.tfvars | grep -v '^$' | sed 's/^/export /')
    else
        warning "Archivo terraform.tfvars no encontrado. Usando valores por defecto."
        export resource_group_name="rg-aks-redis"
        export cluster_name="aks-redis-cluster"
        export location="West Europe"
    fi
    
    # Variables derivadas
    export TF_VAR_resource_group_name="${resource_group_name:-rg-aks-redis}"
    export TF_VAR_cluster_name="${cluster_name:-aks-redis-cluster}"
    export TF_VAR_location="${location:-West Europe}"
    
    success "Variables configuradas"
}

# Función para desplegar infraestructura
deploy_infrastructure() {
    log "Desplegando infraestructura con Terraform..."
    
    cd infra
    
    # Inicializar Terraform
    log "Inicializando Terraform..."
    terraform init
    
    # Planificar cambios
    log "Planificando cambios..."
    terraform plan -out=tfplan
    
    # Aplicar cambios
    log "Aplicando cambios..."
    terraform apply tfplan
    
    # Obtener outputs
    log "Obteniendo outputs de Terraform..."
    export KUBECONFIG="$(pwd)/kubeconfig"
    az aks get-credentials --resource-group "$(terraform output -raw resource_group_name)" --name "$(terraform output -raw cluster_name)" --file "$KUBECONFIG"
    
    cd ..
    success "Infraestructura desplegada correctamente"
}

# Función para configurar kubectl
setup_kubectl() {
    log "Configurando kubectl..."
    
    # Verificar conexión al clúster
    if ! kubectl cluster-info &> /dev/null; then
        error "No se puede conectar al clúster. Verifica la configuración."
        exit 1
    fi
    
    success "kubectl configurado correctamente"
}

# Función para instalar Helm repos
setup_helm() {
    log "Configurando repositorios de Helm..."
    
    # Agregar repositorio de Bitnami
    helm repo add bitnami https://charts.bitnami.com/bitnami
    helm repo add prometheus-community https://prometheus-community.github.io/helm-charts
    helm repo update
    
    success "Repositorios de Helm configurados"
}

# Función para desplegar Redis
deploy_redis() {
    log "Desplegando Redis Cluster..."
    
    # Aplicar manifiestos de Kubernetes
    log "Aplicando manifiestos de Kubernetes..."
    kubectl apply -f k8s/namespace.yaml
    kubectl apply -f k8s/serviceaccount.yaml
    kubectl apply -f k8s/networkpolicy.yaml
    
    # Esperar a que el namespace esté listo
    kubectl wait --for=condition=Ready namespace/redis --timeout=60s
    
    # Instalar Redis con Helm
    log "Instalando Redis Cluster con Helm..."
    helm upgrade --install redis-cluster bitnami/redis \
        --namespace redis \
        --values charts/redis-values.yaml \
        --wait \
        --timeout=10m
    
    # Aplicar HPA
    log "Aplicando HPA..."
    kubectl apply -f k8s/hpa.yaml
    
    success "Redis Cluster desplegado correctamente"
}

# Función para configurar monitoreo
setup_monitoring() {
    log "Configurando monitoreo..."
    
    # Instalar Prometheus si no está instalado
    if ! helm list -n monitoring | grep -q prometheus; then
        log "Instalando Prometheus..."
        kubectl create namespace monitoring --dry-run=client -o yaml | kubectl apply -f -
        helm upgrade --install prometheus prometheus-community/kube-prometheus-stack \
            --namespace monitoring \
            --values monitoring/prometheus-config.yaml \
            --wait \
            --timeout=10m
    fi
    
    # Aplicar configuración de monitoreo para Redis
    kubectl apply -f monitoring/redis-monitoring.yaml
    
    success "Monitoreo configurado correctamente"
}

# Función para verificar el despliegue
verify_deployment() {
    log "Verificando el despliegue..."
    
    # Verificar pods de Redis
    log "Verificando pods de Redis..."
    kubectl get pods -n redis
    
    # Verificar servicios
    log "Verificando servicios..."
    kubectl get svc -n redis
    
    # Verificar HPA
    log "Verificando HPA..."
    kubectl get hpa -n redis
    
    # Verificar estado del clúster Redis
    log "Verificando estado del clúster Redis..."
    kubectl exec -n redis deployment/redis-cluster -- redis-cli cluster nodes
    
    success "Despliegue verificado correctamente"
}

# Función para mostrar información útil
show_info() {
    log "Información del despliegue:"
    
    echo ""
    echo "🔗 Comandos útiles:"
    echo "  kubectl get pods -n redis                    # Ver pods de Redis"
    echo "  kubectl get svc -n redis                     # Ver servicios"
    echo "  kubectl get hpa -n redis                     # Ver HPA"
    echo "  kubectl logs -n redis -l app.kubernetes.io/name=redis  # Ver logs"
    echo ""
    echo "📊 Monitoreo:"
    echo "  kubectl port-forward -n monitoring svc/prometheus-grafana 3000:80  # Grafana"
    echo "  kubectl port-forward -n monitoring svc/prometheus-server 9090:80    # Prometheus"
    echo ""
    echo "🔧 Conectar a Redis:"
    echo "  kubectl exec -n redis -it deployment/redis-cluster -- redis-cli"
    echo ""
    echo "📈 Ver métricas:"
    echo "  kubectl top pods -n redis"
    echo "  kubectl top nodes"
}

# Función principal
main() {
    log "🚀 Iniciando despliegue de Redis Cluster en AKS..."
    
    check_prerequisites
    setup_variables
    deploy_infrastructure
    setup_kubectl
    setup_helm
    deploy_redis
    setup_monitoring
    verify_deployment
    show_info
    
    success "🎉 Despliegue completado exitosamente!"
    log "Redis Cluster está listo para usar en el namespace 'redis'"
}

# Manejo de argumentos
case "${1:-deploy}" in
    "deploy")
        main
        ;;
    "destroy")
        log "🗑️ Destruyendo infraestructura..."
        cd infra
        terraform destroy -auto-approve
        cd ..
        success "Infraestructura destruida"
        ;;
    "status")
        log "📊 Verificando estado del despliegue..."
        verify_deployment
        ;;
    "help")
        echo "Uso: $0 [deploy|destroy|status|help]"
        echo "  deploy  - Desplegar Redis Cluster (por defecto)"
        echo "  destroy - Destruir infraestructura"
        echo "  status  - Verificar estado del despliegue"
        echo "  help    - Mostrar esta ayuda"
        ;;
    *)
        error "Argumento desconocido: $1"
        echo "Usa '$0 help' para ver las opciones disponibles"
        exit 1
        ;;
esac
}

# Ejecutar función principal
main
