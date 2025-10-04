# Makefile para Redis Cluster en AKS
# Autor: DevOps Team
# Versión: 1.0

.PHONY: help install deploy verify destroy clean status logs

# Variables
CLUSTER_NAME ?= aks-redis-cluster
RESOURCE_GROUP ?= rg-aks-redis
NAMESPACE ?= redis
HELM_RELEASE ?= redis-cluster

# Colores
GREEN := \033[0;32m
YELLOW := \033[1;33m
BLUE := \033[0;34m
RED := \033[0;31m
NC := \033[0m # No Color

# Ayuda
help: ## Mostrar ayuda
	@echo "$(BLUE)Redis Cluster en AKS - Comandos disponibles:$(NC)"
	@echo ""
	@grep -E '^[a-zA-Z_-]+:.*?## .*$$' $(MAKEFILE_LIST) | sort | awk 'BEGIN {FS = ":.*?## "}; {printf "  $(GREEN)%-15s$(NC) %s\n", $$1, $$2}'
	@echo ""

# Instalación
install: ## Instalar prerequisitos
	@echo "$(BLUE)Instalando prerequisitos...$(NC)"
	@./scripts/install-prerequisites.sh
	@echo "$(GREEN)✅ Prerequisitos instalados$(NC)"

# Despliegue
deploy: ## Desplegar Redis Cluster
	@echo "$(BLUE)Desplegando Redis Cluster...$(NC)"
	@./scripts/deploy.sh
	@echo "$(GREEN)✅ Redis Cluster desplegado$(NC)"

# Verificación
verify: ## Verificar despliegue
	@echo "$(BLUE)Verificando despliegue...$(NC)"
	@./scripts/verify.sh
	@echo "$(GREEN)✅ Despliegue verificado$(NC)"

# Estado
status: ## Mostrar estado del clúster
	@echo "$(BLUE)Estado del clúster:$(NC)"
	@kubectl get pods -n $(NAMESPACE)
	@kubectl get svc -n $(NAMESPACE)
	@kubectl get hpa -n $(NAMESPACE)

# Logs
logs: ## Mostrar logs de Redis
	@echo "$(BLUE)Logs de Redis:$(NC)"
	@kubectl logs -n $(NAMESPACE) -l app.kubernetes.io/name=redis --tail=50

# Conectar a Redis
connect: ## Conectar a Redis CLI
	@echo "$(BLUE)Conectando a Redis...$(NC)"
	@kubectl exec -n $(NAMESPACE) -it deployment/$(HELM_RELEASE) -- redis-cli

# Monitoreo
monitor: ## Abrir monitoreo
	@echo "$(BLUE)Abriendo monitoreo...$(NC)"
	@echo "Grafana: http://localhost:3000"
	@echo "Prometheus: http://localhost:9090"
	@kubectl port-forward -n monitoring svc/prometheus-grafana 3000:80 &
	@kubectl port-forward -n monitoring svc/prometheus-server 9090:80 &

# Escalar
scale: ## Escalar Redis (uso: make scale REPLICAS=5)
	@echo "$(BLUE)Escalando Redis a $(REPLICAS) réplicas...$(NC)"
	@kubectl scale deployment $(HELM_RELEASE) --replicas=$(REPLICAS) -n $(NAMESPACE)
	@echo "$(GREEN)✅ Redis escalado a $(REPLICAS) réplicas$(NC)"

# Backup
backup: ## Crear backup de Redis
	@echo "$(BLUE)Creando backup de Redis...$(NC)"
	@kubectl exec -n $(NAMESPACE) deployment/$(HELM_RELEASE) -- redis-cli BGSAVE
	@echo "$(GREEN)✅ Backup creado$(NC)"

# Restore
restore: ## Restaurar desde backup
	@echo "$(BLUE)Restaurando desde backup...$(NC)"
	@kubectl exec -n $(NAMESPACE) deployment/$(HELM_RELEASE) -- redis-cli RESTORE key 0 "data"
	@echo "$(GREEN)✅ Restauración completada$(NC)"

# Limpiar
clean: ## Limpiar recursos
	@echo "$(BLUE)Limpiando recursos...$(NC)"
	@kubectl delete namespace $(NAMESPACE) --ignore-not-found=true
	@kubectl delete namespace monitoring --ignore-not-found=true
	@echo "$(GREEN)✅ Recursos limpiados$(NC)"

# Destruir
destroy: ## Destruir infraestructura
	@echo "$(BLUE)Destruyendo infraestructura...$(NC)"
	@./scripts/deploy.sh destroy
	@echo "$(GREEN)✅ Infraestructura destruida$(NC)"

# Actualizar
update: ## Actualizar Redis
	@echo "$(BLUE)Actualizando Redis...$(NC)"
	@helm upgrade $(HELM_RELEASE) bitnami/redis \
		--namespace $(NAMESPACE) \
		--values charts/redis-values.yaml
	@echo "$(GREEN)✅ Redis actualizado$(NC)"

# Reiniciar
restart: ## Reiniciar Redis
	@echo "$(BLUE)Reiniciando Redis...$(NC)"
	@kubectl rollout restart deployment $(HELM_RELEASE) -n $(NAMESPACE)
	@echo "$(GREEN)✅ Redis reiniciado$(NC)"

# Verificar salud
health: ## Verificar salud del clúster
	@echo "$(BLUE)Verificando salud del clúster...$(NC)"
	@kubectl exec -n $(NAMESPACE) deployment/$(HELM_RELEASE) -- redis-cli cluster nodes
	@kubectl exec -n $(NAMESPACE) deployment/$(HELM_RELEASE) -- redis-cli cluster info

# Métricas
metrics: ## Mostrar métricas
	@echo "$(BLUE)Métricas del clúster:$(NC)"
	@kubectl top pods -n $(NAMESPACE)
	@kubectl top nodes

# Configurar
config: ## Configurar variables
	@echo "$(BLUE)Configurando variables...$(NC)"
	@cp infra/terraform.tfvars.example infra/terraform.tfvars
	@echo "$(GREEN)✅ Variables configuradas. Edita infra/terraform.tfvars$(NC)"

# Configurar Azure
setup-azure: ## Configurar Azure automáticamente
	@echo "$(BLUE)Configurando Azure...$(NC)"
	@./scripts/setup-azure.sh
	@echo "$(GREEN)✅ Azure configurado$(NC)"

# Inicializar
init: ## Inicializar proyecto
	@echo "$(BLUE)Inicializando proyecto...$(NC)"
	@make config
	@make install
	@echo "$(GREEN)✅ Proyecto inicializado$(NC)"

# Despliegue completo
all: ## Despliegue completo
	@echo "$(BLUE)Ejecutando despliegue completo...$(NC)"
	@make init
	@make deploy
	@make verify
	@echo "$(GREEN)✅ Despliegue completo finalizado$(NC)"

# Información
info: ## Mostrar información del proyecto
	@echo "$(BLUE)Información del proyecto:$(NC)"
	@echo "  Clúster: $(CLUSTER_NAME)"
	@echo "  Resource Group: $(RESOURCE_GROUP)"
	@echo "  Namespace: $(NAMESPACE)"
	@echo "  Helm Release: $(HELM_RELEASE)"
	@echo ""
	@echo "$(BLUE)Comandos útiles:$(NC)"
	@echo "  make deploy    - Desplegar Redis Cluster"
	@echo "  make verify    - Verificar despliegue"
	@echo "  make status    - Ver estado"
	@echo "  make logs      - Ver logs"
	@echo "  make connect   - Conectar a Redis"
	@echo "  make monitor   - Abrir monitoreo"
	@echo "  make destroy   - Destruir infraestructura"

# Por defecto
.DEFAULT_GOAL := help
