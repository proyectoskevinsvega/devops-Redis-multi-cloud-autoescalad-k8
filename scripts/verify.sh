#!/bin/bash

# Script de verificación para Redis Cluster en AKS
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

# Función para verificar namespace
check_namespace() {
    log "Verificando namespace 'redis'..."
    
    if kubectl get namespace redis &> /dev/null; then
        success "Namespace 'redis' existe"
        
        # Verificar ResourceQuota
        if kubectl get resourcequota redis-quota -n redis &> /dev/null; then
            success "ResourceQuota configurado"
        else
            warning "ResourceQuota no encontrado"
        fi
        
        # Verificar LimitRange
        if kubectl get limitrange redis-limits -n redis &> /dev/null; then
            success "LimitRange configurado"
        else
            warning "LimitRange no encontrado"
        fi
    else
        error "Namespace 'redis' no existe"
        return 1
    fi
}

# Función para verificar pods
check_pods() {
    log "Verificando pods de Redis..."
    
    # Verificar pods de Redis
    local redis_pods=$(kubectl get pods -n redis -l app.kubernetes.io/name=redis --no-headers | wc -l)
    
    if [ "$redis_pods" -gt 0 ]; then
        success "Encontrados $redis_pods pods de Redis"
        
        # Verificar estado de los pods
        local running_pods=$(kubectl get pods -n redis -l app.kubernetes.io/name=redis --field-selector=status.phase=Running --no-headers | wc -l)
        
        if [ "$running_pods" -eq "$redis_pods" ]; then
            success "Todos los pods de Redis están ejecutándose"
        else
            warning "Algunos pods de Redis no están ejecutándose ($running_pods/$redis_pods)"
        fi
        
        # Mostrar detalles de los pods
        echo ""
        log "Detalles de los pods:"
        kubectl get pods -n redis -l app.kubernetes.io/name=redis -o wide
    else
        error "No se encontraron pods de Redis"
        return 1
    fi
}

# Función para verificar servicios
check_services() {
    log "Verificando servicios de Redis..."
    
    local redis_services=$(kubectl get svc -n redis --no-headers | wc -l)
    
    if [ "$redis_services" -gt 0 ]; then
        success "Encontrados $redis_services servicios de Redis"
        
        echo ""
        log "Servicios disponibles:"
        kubectl get svc -n redis
    else
        error "No se encontraron servicios de Redis"
        return 1
    fi
}

# Función para verificar HPA
check_hpa() {
    log "Verificando HPA..."
    
    if kubectl get hpa -n redis &> /dev/null; then
        success "HPA configurado"
        
        echo ""
        log "Estado del HPA:"
        kubectl get hpa -n redis
    else
        warning "HPA no encontrado"
    fi
}

# Función para verificar clúster Redis
check_redis_cluster() {
    log "Verificando clúster Redis..."
    
    # Intentar conectar al clúster Redis
    if kubectl exec -n redis deployment/redis-cluster -- redis-cli cluster nodes &> /dev/null; then
        success "Clúster Redis accesible"
        
        echo ""
        log "Nodos del clúster Redis:"
        kubectl exec -n redis deployment/redis-cluster -- redis-cli cluster nodes
    else
        warning "No se puede conectar al clúster Redis"
    fi
}

# Función para verificar métricas
check_metrics() {
    log "Verificando métricas..."
    
    # Verificar pods de métricas
    local metrics_pods=$(kubectl get pods -n redis -l app.kubernetes.io/component=metrics --no-headers | wc -l)
    
    if [ "$metrics_pods" -gt 0 ]; then
        success "Pods de métricas encontrados ($metrics_pods)"
    else
        warning "No se encontraron pods de métricas"
    fi
    
    # Verificar ServiceMonitor
    if kubectl get servicemonitor -n redis &> /dev/null; then
        success "ServiceMonitor configurado"
    else
        warning "ServiceMonitor no encontrado"
    fi
}

# Función para verificar seguridad
check_security() {
    log "Verificando configuración de seguridad..."
    
    # Verificar ServiceAccount
    if kubectl get serviceaccount redis-service-account -n redis &> /dev/null; then
        success "ServiceAccount configurado"
    else
        warning "ServiceAccount no encontrado"
    fi
    
    # Verificar NetworkPolicies
    local network_policies=$(kubectl get networkpolicy -n redis --no-headers | wc -l)
    
    if [ "$network_policies" -gt 0 ]; then
        success "NetworkPolicies configuradas ($network_policies)"
    else
        warning "NetworkPolicies no encontradas"
    fi
    
    # Verificar RBAC
    if kubectl get role redis-role -n redis &> /dev/null; then
        success "RBAC configurado"
    else
        warning "RBAC no encontrado"
    fi
}

# Función para verificar recursos
check_resources() {
    log "Verificando uso de recursos..."
    
    echo ""
    log "Uso de CPU y memoria por pod:"
    kubectl top pods -n redis 2>/dev/null || warning "No se pueden obtener métricas de recursos"
    
    echo ""
    log "Uso de CPU y memoria por nodo:"
    kubectl top nodes 2>/dev/null || warning "No se pueden obtener métricas de nodos"
}

# Función para verificar logs
check_logs() {
    log "Verificando logs de Redis..."
    
    echo ""
    log "Últimas líneas de logs de Redis:"
    kubectl logs -n redis -l app.kubernetes.io/name=redis --tail=10 2>/dev/null || warning "No se pueden obtener logs"
}

# Función para verificar conectividad
check_connectivity() {
    log "Verificando conectividad..."
    
    # Verificar conectividad interna
    if kubectl exec -n redis deployment/redis-cluster -- redis-cli ping &> /dev/null; then
        success "Redis responde a ping"
    else
        error "Redis no responde a ping"
        return 1
    fi
    
    # Verificar información del clúster
    echo ""
    log "Información del clúster Redis:"
    kubectl exec -n redis deployment/redis-cluster -- redis-cli info replication 2>/dev/null || warning "No se puede obtener información de replicación"
}

# Función para mostrar resumen
show_summary() {
    log "📊 Resumen del despliegue:"
    
    echo ""
    echo "🔍 Estado de los componentes:"
    echo "  Namespace: $(kubectl get namespace redis &> /dev/null && echo "✅ Existe" || echo "❌ No existe")"
    echo "  Pods: $(kubectl get pods -n redis -l app.kubernetes.io/name=redis --no-headers | wc -l) pods"
    echo "  Servicios: $(kubectl get svc -n redis --no-headers | wc -l) servicios"
    echo "  HPA: $(kubectl get hpa -n redis --no-headers | wc -l) HPA"
    echo "  NetworkPolicies: $(kubectl get networkpolicy -n redis --no-headers | wc -l) políticas"
    
    echo ""
    echo "🔗 Comandos útiles:"
    echo "  kubectl get pods -n redis                    # Ver pods"
    echo "  kubectl get svc -n redis                     # Ver servicios"
    echo "  kubectl get hpa -n redis                     # Ver HPA"
    echo "  kubectl logs -n redis -l app.kubernetes.io/name=redis  # Ver logs"
    echo "  kubectl exec -n redis -it deployment/redis-cluster -- redis-cli  # Conectar a Redis"
}

# Función principal
main() {
    log "🔍 Verificando despliegue de Redis Cluster..."
    
    check_namespace
    check_pods
    check_services
    check_hpa
    check_redis_cluster
    check_metrics
    check_security
    check_resources
    check_logs
    check_connectivity
    show_summary
    
    success "🎉 Verificación completada!"
}

# Ejecutar función principal
main
