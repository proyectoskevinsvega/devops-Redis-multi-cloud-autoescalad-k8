# Variables de configuración para el clúster AKS

variable "resource_group_name" {
  description = "Nombre del Resource Group"
  type        = string
  default     = "rg-aks-redis"
}

variable "location" {
  description = "Región de Azure donde se desplegará el clúster"
  type        = string
  default     = "West Europe"
}

variable "cluster_name" {
  description = "Nombre del clúster AKS"
  type        = string
  default     = "aks-redis-cluster"
}

variable "kubernetes_version" {
  description = "Versión de Kubernetes"
  type        = string
  default     = "1.28"
}

variable "system_node_vm_size" {
  description = "Tamaño de VM para el nodo pool del sistema"
  type        = string
  default     = "Standard_D2s_v3"
}

variable "system_node_count" {
  description = "Número inicial de nodos del sistema"
  type        = number
  default     = 1
}

variable "redis_node_vm_size" {
  description = "Tamaño de VM para el nodo pool de Redis"
  type        = string
  default     = "Standard_D4s_v3"
}

variable "redis_node_count" {
  description = "Número inicial de nodos para Redis"
  type        = number
  default     = 2
}

variable "tags" {
  description = "Tags para los recursos de Azure"
  type        = map(string)
  default = {
    Environment = "Production"
    Project     = "Redis-Cluster"
    ManagedBy   = "Terraform"
  }
}

variable "enable_monitoring" {
  description = "Habilitar Azure Monitor"
  type        = bool
  default     = true
}

variable "enable_acr" {
  description = "Habilitar Azure Container Registry"
  type        = bool
  default     = true
}

variable "network_plugin" {
  description = "Plugin de red para AKS"
  type        = string
  default     = "azure"
  validation {
    condition     = contains(["azure", "kubenet"], var.network_plugin)
    error_message = "El plugin de red debe ser 'azure' o 'kubenet'."
  }
}

variable "enable_auto_scaling" {
  description = "Habilitar autoescalado del clúster"
  type        = bool
  default     = true
}

variable "max_nodes" {
  description = "Número máximo de nodos en el clúster"
  type        = number
  default     = 10
}

variable "min_nodes" {
  description = "Número mínimo de nodos en el clúster"
  type        = number
  default     = 1
}
