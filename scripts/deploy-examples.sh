#!/bin/bash

# Script para desplegar aplicaciones de ejemplo conectadas a Redis Cluster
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

# Función para verificar que Redis esté ejecutándose
check_redis() {
    log "Verificando que Redis Cluster esté ejecutándose..."
    
    if ! kubectl get pods -n redis -l app.kubernetes.io/name=redis | grep -q Running; then
        error "Redis Cluster no está ejecutándose. Ejecuta primero: ./scripts/deploy.sh"
        exit 1
    fi
    
    success "Redis Cluster está ejecutándose"
}

# Función para desplegar aplicación Node.js
deploy_nodejs() {
    log "Desplegando aplicación Node.js..."
    
    # Verificar que el archivo existe
    if [ ! -f "examples/kubernetes/nodejs-deployment.yaml" ]; then
        error "Archivo nodejs-deployment.yaml no encontrado"
        exit 1
    fi
    
    # Aplicar deployment
    kubectl apply -f examples/kubernetes/nodejs-deployment.yaml
    
    # Esperar a que esté listo
    kubectl wait --for=condition=available deployment/nodejs-backend --timeout=300s
    
    success "Aplicación Node.js desplegada"
}

# Función para desplegar aplicación Python
deploy_python() {
    log "Desplegando aplicación Python..."
    
    # Verificar que el archivo existe
    if [ ! -f "examples/kubernetes/python-deployment.yaml" ]; then
        error "Archivo python-deployment.yaml no encontrado"
        exit 1
    fi
    
    # Aplicar deployment
    kubectl apply -f examples/kubernetes/python-deployment.yaml
    
    # Esperar a que esté listo
    kubectl wait --for=condition=available deployment/python-backend --timeout=300s
    
    success "Aplicación Python desplegada"
}

# Función para desplegar aplicación Java
deploy_java() {
    log "Desplegando aplicación Java..."
    
    # Verificar que el archivo existe
    if [ ! -f "examples/kubernetes/java-deployment.yaml" ]; then
        error "Archivo java-deployment.yaml no encontrado"
        exit 1
    fi
    
    # Aplicar deployment
    kubectl apply -f examples/kubernetes/java-deployment.yaml
    
    # Esperar a que esté listo
    kubectl wait --for=condition=available deployment/java-backend --timeout=300s
    
    success "Aplicación Java desplegada"
}

# Función para desplegar aplicación Go
deploy_go() {
    log "Desplegando aplicación Go..."
    
    # Verificar que el archivo existe
    if [ ! -f "examples/kubernetes/go-deployment.yaml" ]; then
        error "Archivo go-deployment.yaml no encontrado"
        exit 1
    fi
    
    # Aplicar deployment
    kubectl apply -f examples/kubernetes/go-deployment.yaml
    
    # Esperar a que esté listo
    kubectl wait --for=condition=available deployment/go-backend --timeout=300s
    
    success "Aplicación Go desplegada"
}

# Función para verificar despliegues
verify_deployments() {
    log "Verificando despliegues..."
    
    echo ""
    log "Estado de las aplicaciones:"
    kubectl get deployments -l app=nodejs-backend,app=python-backend,app=java-backend,app=go-backend
    
    echo ""
    log "Servicios disponibles:"
    kubectl get services -l app=nodejs-backend,app=python-backend,app=java-backend,app=go-backend
    
    echo ""
    log "Pods ejecutándose:"
    kubectl get pods -l app=nodejs-backend,app=python-backend,app=java-backend,app=go-backend
}

# Función para mostrar información de conexión
show_connection_info() {
    log "📊 Información de conexión:"
    
    echo ""
    echo "🔗 Endpoints de las aplicaciones:"
    echo "  Node.js:   http://$(kubectl get svc nodejs-backend-service -o jsonpath='{.spec.clusterIP}')"
    echo "  Python:    http://$(kubectl get svc python-backend-service -o jsonpath='{.spec.clusterIP}')"
    echo "  Java:      http://$(kubectl get svc java-backend-service -o jsonpath='{.spec.clusterIP}')"
    echo "  Go:        http://$(kubectl get svc go-backend-service -o jsonpath='{.spec.clusterIP}')"
    
    echo ""
    echo "🔗 Redis Cluster:"
    echo "  Host: redis-cluster.redis.svc.cluster.local"
    echo "  Puerto: 6379"
    
    echo ""
    echo "📋 Comandos útiles:"
    echo "  kubectl get pods -l app=nodejs-backend,app=python-backend,app=java-backend,app=go-backend"
    echo "  kubectl logs -l app=nodejs-backend"
    echo "  kubectl logs -l app=python-backend"
    echo "  kubectl logs -l app=java-backend"
    echo "  kubectl logs -l app=go-backend"
    echo "  kubectl port-forward svc/nodejs-backend-service 3000:80"
    echo "  kubectl port-forward svc/python-backend-service 5000:80"
    echo "  kubectl port-forward svc/java-backend-service 8080:80"
    echo "  kubectl port-forward svc/go-backend-service 8080:80"
    
    echo ""
    echo "🧪 Probar conexión:"
    echo "  curl http://localhost:3000/health"
    echo "  curl http://localhost:5000/health"
    echo "  curl http://localhost:8080/actuator/health"
    echo "  curl http://localhost:8080/health"
}

# Función para crear port-forward
create_port_forward() {
    log "Creando port-forward para las aplicaciones..."
    
    echo ""
    echo "🔗 Port-forward activo:"
    echo "  Node.js:   kubectl port-forward svc/nodejs-backend-service 3000:80"
    echo "  Python:    kubectl port-forward svc/python-backend-service 5000:80"
    echo "  Java:      kubectl port-forward svc/java-backend-service 8080:80"
    echo "  Go:        kubectl port-forward svc/go-backend-service 8080:80"
    
    echo ""
    echo "🌐 URLs de acceso:"
    echo "  Node.js:   http://localhost:3000"
    echo "  Python:    http://localhost:5000"
    echo "  Java:      http://localhost:8080"
    echo "  Go:        http://localhost:8080"
}

# Función para limpiar despliegues
cleanup() {
    log "Limpiando despliegues de ejemplo..."
    
    kubectl delete -f examples/kubernetes/nodejs-deployment.yaml --ignore-not-found=true
    kubectl delete -f examples/kubernetes/python-deployment.yaml --ignore-not-found=true
    kubectl delete -f examples/kubernetes/java-deployment.yaml --ignore-not-found=true
    kubectl delete -f examples/kubernetes/go-deployment.yaml --ignore-not-found=true
    
    success "Despliegues de ejemplo limpiados"
}

# Función para mostrar ayuda
show_help() {
    echo "Uso: $0 [nodejs|python|java|go|all|cleanup|help]"
    echo ""
    echo "Comandos disponibles:"
    echo "  nodejs    - Desplegar aplicación Node.js"
    echo "  python    - Desplegar aplicación Python"
    echo "  java      - Desplegar aplicación Java"
    echo "  go        - Desplegar aplicación Go"
    echo "  all       - Desplegar todas las aplicaciones"
    echo "  cleanup   - Limpiar despliegues de ejemplo"
    echo "  help      - Mostrar esta ayuda"
    echo ""
    echo "Ejemplos:"
    echo "  $0 all                    # Desplegar todas las aplicaciones"
    echo "  $0 nodejs                 # Desplegar solo Node.js"
    echo "  $0 cleanup                # Limpiar todo"
}

# Función principal
main() {
    case "${1:-all}" in
        "nodejs")
            check_redis
            deploy_nodejs
            verify_deployments
            show_connection_info
            ;;
        "python")
            check_redis
            deploy_python
            verify_deployments
            show_connection_info
            ;;
        "java")
            check_redis
            deploy_java
            verify_deployments
            show_connection_info
            ;;
        "go")
            check_redis
            deploy_go
            verify_deployments
            show_connection_info
            ;;
        "all")
            check_redis
            deploy_nodejs
            deploy_python
            deploy_java
            deploy_go
            verify_deployments
            show_connection_info
            create_port_forward
            ;;
        "cleanup")
            cleanup
            ;;
        "help")
            show_help
            ;;
        *)
            error "Argumento desconocido: $1"
            show_help
            exit 1
            ;;
    esac
}

# Ejecutar función principal
main "$@"
