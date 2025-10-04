# Changelog - Redis Cluster en AKS

Todas las notables cambios a este proyecto serán documentadas en este archivo.

## [1.0.0] - 2024-01-XX

### Agregado
- **Infraestructura completa con Terraform**
  - Clúster AKS con autoescalado habilitado
  - Virtual Network con subnets dedicadas
  - Azure Container Registry
  - Log Analytics Workspace
  - Application Insights

- **Redis Cluster con Helm (Bitnami chart)**
  - 6 nodos (3 masters + 3 replicas)
  - Persistencia habilitada con Azure Disk
  - Configuración optimizada para producción
  - Métricas habilitadas

- **Autoescalado horizontal y vertical**
  - HPA configurado para CPU (70%) y memoria (80%)
  - Cluster Autoscaler para nodos
  - Pod Disruption Budget

- **Seguridad y buenas prácticas**
  - ServiceAccount dedicado para Redis
  - NetworkPolicies restrictivas
  - RBAC configurado
  - Resource Limits y Requests

- **Monitoreo y alertas**
  - Prometheus con métricas de Redis
  - Grafana con dashboards personalizados
  - AlertManager con reglas de alertas
  - Integración con Azure Monitor

- **Scripts de automatización**
  - Script de despliegue completo
  - Script de verificación
  - Script de instalación de prerequisitos
  - Makefile con comandos útiles

- **Documentación completa**
  - README con información general
  - Guía de despliegue paso a paso
  - Troubleshooting y mantenimiento
  - Referencias y enlaces útiles

### Características técnicas
- **Kubernetes**: Versión 1.28+
- **Redis**: Versión 7.0+ (imagen oficial)
- **Helm**: Chart de Bitnami
- **Terraform**: Versión 1.0+
- **Monitoreo**: Prometheus + Grafana
- **Seguridad**: NetworkPolicies + RBAC

### Configuración de producción
- **Recursos**: CPU y memoria limitados
- **Persistencia**: Azure Disk Premium
- **Red**: Azure CNI con NetworkPolicies
- **Logs**: Centralizados en Azure Monitor
- **Backup**: Configuración para RDB y AOF

### Próximas versiones
- [ ] Soporte para Redis 7.2+
- [ ] Integración con Azure Key Vault
- [ ] Backup automático con Azure Backup
- [ ] Soporte para múltiples regiones
- [ ] Configuración de TLS/SSL
- [ ] Integración con Azure Active Directory
