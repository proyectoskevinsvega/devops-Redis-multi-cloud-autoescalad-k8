# 🚀 Aplicación Go con Redis Cluster

Aplicación de ejemplo en Go usando Gin y Redis Cluster para AKS.

## 📋 Características

- **Framework**: Gin (HTTP web framework)
- **Redis**: go-redis/redis/v8 con soporte para cluster
- **Logging**: Logrus
- **Configuración**: godotenv
- **Docker**: Multi-stage build optimizado
- **Kubernetes**: Deployment con HPA y health checks

## 🛠️ Instalación y Uso

### **Prerequisitos**
- Go 1.21+
- Docker (opcional)
- Kubernetes (para despliegue)

### **Instalación Local**
```bash
# Clonar y navegar al directorio
cd examples/go-gin

# Instalar dependencias
go mod tidy

# Configurar variables de entorno
cp env.example .env
# Editar .env con tus valores

# Ejecutar aplicación
go run main.go
```

### **Construcción con Docker**
```bash
# Construir imagen
docker build -t go-backend:latest .

# Ejecutar contenedor
docker run -p 8080:8080 \
  -e REDIS_HOST=redis-cluster.redis.svc.cluster.local \
  -e REDIS_PORT=6379 \
  go-backend:latest
```

### **Despliegue en Kubernetes**
```bash
# Desplegar desde el directorio raíz
./scripts/deploy-examples.sh go

# O aplicar manualmente
kubectl apply -f examples/kubernetes/go-deployment.yaml
```

## 🔗 APIs Disponibles

### **Caché**
- `GET /cache/:key` - Obtener valor del caché
- `POST /cache` - Establecer valor en el caché
- `DELETE /cache/:key` - Eliminar valor del caché

### **Sesiones**
- `POST /session` - Crear sesión
- `GET /session/:userId` - Obtener sesión

### **Colas**
- `POST /queue/:queueName` - Agregar a la cola
- `GET /queue/:queueName` - Obtener de la cola

### **Sistema**
- `GET /health` - Verificar salud del sistema
- `GET /cluster/info` - Información del cluster Redis

## 📊 Ejemplos de Uso

### **Caché**
```bash
# Establecer valor
curl -X POST http://localhost:8080/cache \
  -H "Content-Type: application/json" \
  -d '{"key": "user:123", "value": "John Doe", "ttl": 3600}'

# Obtener valor
curl http://localhost:8080/cache/user:123

# Eliminar valor
curl -X DELETE http://localhost:8080/cache/user:123
```

### **Sesiones**
```bash
# Crear sesión
curl -X POST http://localhost:8080/session \
  -H "Content-Type: application/json" \
  -d '{"userId": "123", "sessionData": {"name": "John", "role": "admin"}}'

# Obtener sesión
curl http://localhost:8080/session/123
```

### **Colas**
```bash
# Agregar a la cola
curl -X POST http://localhost:8080/queue/emails \
  -H "Content-Type: application/json" \
  -d '{"data": {"to": "user@example.com", "subject": "Hello"}}'

# Obtener de la cola
curl http://localhost:8080/queue/emails
```

### **Salud del Sistema**
```bash
# Verificar salud
curl http://localhost:8080/health

# Información del cluster
curl http://localhost:8080/cluster/info
```

## ⚙️ Configuración

### **Variables de Entorno**
```bash
# Redis Cluster
REDIS_HOST=redis-cluster.redis.svc.cluster.local
REDIS_PORT=6379

# Aplicación
PORT=8080
GIN_MODE=release

# Logging
LOG_LEVEL=info

# Seguridad
JWT_SECRET=your-jwt-secret-here
CORS_ORIGIN=*

# Caché
CACHE_TTL=3600
SESSION_TTL=3600
```

### **Configuración de Redis**
```go
// Configuración del cliente Redis Cluster
rdb := redis.NewClusterClient(&redis.ClusterOptions{
    Addrs: []string{"redis-cluster.redis.svc.cluster.local:6379"},
    MaxRetries:      3,
    MinRetryBackoff: 8 * time.Millisecond,
    MaxRetryBackoff: 512 * time.Millisecond,
    DialTimeout:     5 * time.Second,
    ReadTimeout:     3 * time.Second,
    WriteTimeout:    3 * time.Second,
    PoolSize:        10,
    MinIdleConns:    5,
    MaxConnAge:      30 * time.Minute,
    PoolTimeout:     4 * time.Second,
    IdleTimeout:     5 * time.Minute,
    IdleCheckFreq:   1 * time.Minute,
})
```

## 🐳 Docker

### **Multi-stage Build**
```dockerfile
# Builder stage
FROM golang:1.21-alpine AS builder
WORKDIR /app
COPY go.mod go.sum ./
RUN go mod download
COPY . .
RUN CGO_ENABLED=0 GOOS=linux go build -a -installsuffix cgo -o main .

# Final stage
FROM alpine:latest
RUN apk --no-cache add ca-certificates
RUN adduser -D -s /bin/sh appuser
WORKDIR /app
COPY --from=builder /app/main .
RUN chown appuser:appuser main
USER appuser
EXPOSE 8080
CMD ["./main"]
```

## ☸️ Kubernetes

### **Deployment**
```yaml
apiVersion: apps/v1
kind: Deployment
metadata:
  name: go-backend
spec:
  replicas: 3
  selector:
    matchLabels:
      app: go-backend
  template:
    spec:
      containers:
      - name: go-backend
        image: go-backend:latest
        ports:
        - containerPort: 8080
        env:
        - name: REDIS_HOST
          value: "redis-cluster.redis.svc.cluster.local"
        - name: REDIS_PORT
          value: "6379"
        resources:
          requests:
            memory: "256Mi"
            cpu: "250m"
          limits:
            memory: "512Mi"
            cpu: "500m"
        livenessProbe:
          httpGet:
            path: /health
            port: 8080
        readinessProbe:
          httpGet:
            path: /health
            port: 8080
```

### **HPA**
```yaml
apiVersion: autoscaling/v2
kind: HorizontalPodAutoscaler
metadata:
  name: go-backend-hpa
spec:
  scaleTargetRef:
    apiVersion: apps/v1
    kind: Deployment
    name: go-backend
  minReplicas: 3
  maxReplicas: 10
  metrics:
  - type: Resource
    resource:
      name: cpu
      target:
        type: Utilization
        averageUtilization: 70
```

## 📈 Monitoreo

### **Health Check**
```bash
# Verificar salud
curl http://localhost:8080/health

# Respuesta esperada
{
  "status": "healthy",
  "redis": "connected",
  "cluster": {
    "nodes": 6,
    "info": "cluster_state:ok"
  },
  "timestamp": "2024-01-01T12:00:00Z"
}
```

### **Logs**
```bash
# Ver logs de la aplicación
kubectl logs -l app=go-backend

# Ver logs en tiempo real
kubectl logs -f deployment/go-backend
```

## 🚨 Troubleshooting

### **Problemas Comunes**

#### **1. Error de conexión a Redis**
```bash
# Verificar que Redis esté ejecutándose
kubectl get pods -n redis

# Verificar conectividad
kubectl exec -it deployment/go-backend -- nc -zv redis-cluster.redis.svc.cluster.local 6379
```

#### **2. Error de DNS**
```bash
# Verificar DNS interno
kubectl exec -it deployment/go-backend -- nslookup redis-cluster.redis.svc.cluster.local
```

#### **3. Error de recursos**
```bash
# Verificar recursos disponibles
kubectl describe nodes
kubectl top nodes
```

## 📚 Dependencias

### **Principales**
- `github.com/gin-gonic/gin` - HTTP web framework
- `github.com/go-redis/redis/v8` - Cliente Redis
- `github.com/joho/godotenv` - Variables de entorno
- `github.com/sirupsen/logrus` - Logging

### **Instalación**
```bash
go mod tidy
```

## 🎯 Próximos Pasos

1. **Personalizar configuración** según tus necesidades
2. **Agregar autenticación** con JWT
3. **Implementar métricas** con Prometheus
4. **Configurar logging** centralizado
5. **Agregar tests** unitarios e integración

¡Tu aplicación Go está lista para conectarse a Redis Cluster en AKS! 🚀
