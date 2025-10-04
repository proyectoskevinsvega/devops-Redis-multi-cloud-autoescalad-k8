# 🔗 Guía de Conexión de Backend a Redis Cluster

Esta guía te muestra cómo conectar tu aplicación backend a Redis Cluster desplegado en AKS.

## 📋 Información de Conexión

### **Datos de Conexión a Redis**

```bash
# Obtener información de conexión
kubectl get svc -n redis

# Obtener endpoint interno
kubectl get svc redis-cluster -n redis -o jsonpath='{.spec.clusterIP}'

# Obtener puerto
kubectl get svc redis-cluster -n redis -o jsonpath='{.spec.ports[0].port}'
```

### **Configuración de Conexión**
- **Host**: `redis-cluster.redis.svc.cluster.local` (interno)
- **Puerto**: `6379`
- **Modo**: Cluster
- **Autenticación**: Sin contraseña (configuración por defecto)

## 🚀 Ejemplos de Conexión por Lenguaje

### **1. Node.js / JavaScript**

#### **Instalación de dependencias**
```bash
npm install redis ioredis
```

#### **Código de conexión**
```javascript
// redis-client.js
const Redis = require('ioredis');

// Configuración para Redis Cluster
const redis = new Redis.Cluster([
  {
    host: 'redis-cluster.redis.svc.cluster.local',
    port: 6379,
  }
], {
  redisOptions: {
    // Configuración adicional si es necesaria
  },
  enableReadyCheck: false,
  maxRetriesPerRequest: null,
});

// Función de conexión
async function connectRedis() {
  try {
    await redis.ping();
    console.log('✅ Conectado a Redis Cluster');
    return redis;
  } catch (error) {
    console.error('❌ Error conectando a Redis:', error);
    throw error;
  }
}

// Ejemplo de uso
async function example() {
  const client = await connectRedis();
  
  // Operaciones básicas
  await client.set('key', 'value');
  const value = await client.get('key');
  console.log('Valor obtenido:', value);
  
  // Operaciones de cluster
  const nodes = await client.nodes();
  console.log('Nodos del cluster:', nodes.length);
}

module.exports = { connectRedis, redis };
```

#### **Uso con Express.js**
```javascript
// app.js
const express = require('express');
const { connectRedis } = require('./redis-client');

const app = express();
const port = 3000;

// Middleware para Redis
app.use(async (req, res, next) => {
  try {
    req.redis = await connectRedis();
    next();
  } catch (error) {
    res.status(500).json({ error: 'Error de conexión a Redis' });
  }
});

// Rutas de ejemplo
app.get('/cache/:key', async (req, res) => {
  try {
    const value = await req.redis.get(req.params.key);
    res.json({ key: req.params.key, value });
  } catch (error) {
    res.status(500).json({ error: error.message });
  }
});

app.post('/cache', async (req, res) => {
  try {
    const { key, value } = req.body;
    await req.redis.set(key, value);
    res.json({ success: true, key, value });
  } catch (error) {
    res.status(500).json({ error: error.message });
  }
});

app.listen(port, () => {
  console.log(`🚀 Servidor ejecutándose en puerto ${port}`);
});
```

### **2. Python**

#### **Instalación de dependencias**
```bash
pip install redis-py-cluster
```

#### **Código de conexión**
```python
# redis_client.py
from rediscluster import RedisCluster
import redis

class RedisClusterClient:
    def __init__(self):
        self.startup_nodes = [
            {"host": "redis-cluster.redis.svc.cluster.local", "port": "6379"}
        ]
        self.redis_client = None
    
    def connect(self):
        try:
            self.redis_client = RedisCluster(
                startup_nodes=self.startup_nodes,
                decode_responses=True,
                skip_full_coverage_check=True,
                health_check_interval=30
            )
            # Verificar conexión
            self.redis_client.ping()
            print("✅ Conectado a Redis Cluster")
            return True
        except Exception as e:
            print(f"❌ Error conectando a Redis: {e}")
            return False
    
    def get(self, key):
        return self.redis_client.get(key)
    
    def set(self, key, value):
        return self.redis_client.set(key, value)
    
    def delete(self, key):
        return self.redis_client.delete(key)
    
    def get_cluster_info(self):
        return self.redis_client.cluster_nodes()

# Ejemplo de uso
if __name__ == "__main__":
    client = RedisClusterClient()
    if client.connect():
        # Operaciones básicas
        client.set("test_key", "test_value")
        value = client.get("test_key")
        print(f"Valor obtenido: {value}")
        
        # Información del cluster
        nodes = client.get_cluster_info()
        print(f"Nodos del cluster: {len(nodes)}")
```

#### **Uso con Flask**
```python
# app.py
from flask import Flask, request, jsonify
from redis_client import RedisClusterClient

app = Flask(__name__)
redis_client = RedisClusterClient()

@app.before_request
def before_request():
    if not redis_client.connect():
        return jsonify({"error": "Error de conexión a Redis"}), 500

@app.route('/cache/<key>', methods=['GET'])
def get_cache(key):
    try:
        value = redis_client.get(key)
        return jsonify({"key": key, "value": value})
    except Exception as e:
        return jsonify({"error": str(e)}), 500

@app.route('/cache', methods=['POST'])
def set_cache():
    try:
        data = request.get_json()
        key = data.get('key')
        value = data.get('value')
        
        redis_client.set(key, value)
        return jsonify({"success": True, "key": key, "value": value})
    except Exception as e:
        return jsonify({"error": str(e)}), 500

if __name__ == '__main__':
    app.run(host='0.0.0.0', port=5000)
```

### **3. Java / Spring Boot**

#### **Dependencias Maven**
```xml
<!-- pom.xml -->
<dependencies>
    <dependency>
        <groupId>org.springframework.boot</groupId>
        <artifactId>spring-boot-starter-data-redis</artifactId>
    </dependency>
    <dependency>
        <groupId>redis.clients</groupId>
        <artifactId>jedis</artifactId>
    </dependency>
</dependencies>
```

#### **Configuración de Redis**
```java
// RedisConfig.java
@Configuration
@EnableCaching
public class RedisConfig {
    
    @Bean
    public JedisConnectionFactory jedisConnectionFactory() {
        RedisClusterConfiguration clusterConfig = new RedisClusterConfiguration();
        clusterConfig.addClusterNode("redis-cluster.redis.svc.cluster.local", 6379);
        
        JedisConnectionFactory factory = new JedisConnectionFactory(clusterConfig);
        return factory;
    }
    
    @Bean
    public RedisTemplate<String, Object> redisTemplate() {
        RedisTemplate<String, Object> template = new RedisTemplate<>();
        template.setConnectionFactory(jedisConnectionFactory());
        template.setDefaultSerializer(new StringRedisSerializer());
        return template;
    }
    
    @Bean
    public CacheManager cacheManager() {
        RedisCacheManager.Builder builder = RedisCacheManager
            .RedisCacheManagerBuilder
            .fromConnectionFactory(jedisConnectionFactory())
            .cacheDefaults(cacheConfiguration());
        return builder.build();
    }
    
    private RedisCacheConfiguration cacheConfiguration() {
        return RedisCacheConfiguration.defaultCacheConfig()
            .entryTtl(Duration.ofMinutes(60));
    }
}
```

#### **Servicio de Redis**
```java
// RedisService.java
@Service
public class RedisService {
    
    @Autowired
    private RedisTemplate<String, Object> redisTemplate;
    
    public void set(String key, Object value) {
        redisTemplate.opsForValue().set(key, value);
    }
    
    public Object get(String key) {
        return redisTemplate.opsForValue().get(key);
    }
    
    public void delete(String key) {
        redisTemplate.delete(key);
    }
    
    public boolean exists(String key) {
        return redisTemplate.hasKey(key);
    }
}
```

#### **Controlador REST**
```java
// CacheController.java
@RestController
@RequestMapping("/api/cache")
public class CacheController {
    
    @Autowired
    private RedisService redisService;
    
    @GetMapping("/{key}")
    public ResponseEntity<Object> getCache(@PathVariable String key) {
        try {
            Object value = redisService.get(key);
            return ResponseEntity.ok(value);
        } catch (Exception e) {
            return ResponseEntity.status(500).body("Error: " + e.getMessage());
        }
    }
    
    @PostMapping
    public ResponseEntity<String> setCache(@RequestBody Map<String, Object> data) {
        try {
            String key = (String) data.get("key");
            Object value = data.get("value");
            redisService.set(key, value);
            return ResponseEntity.ok("Cache actualizado");
        } catch (Exception e) {
            return ResponseEntity.status(500).body("Error: " + e.getMessage());
        }
    }
}
```

### **4. Go / Gin**

#### **Instalación de dependencias**
```bash
go mod init redis-cluster-backend
go get github.com/gin-gonic/gin
go get github.com/go-redis/redis/v8
go get github.com/joho/godotenv
go get github.com/sirupsen/logrus
```

#### **Código de conexión**
```go
// main.go
package main

import (
    "context"
    "github.com/gin-gonic/gin"
    "github.com/go-redis/redis/v8"
    "github.com/joho/godotenv"
    "os"
)

var redisClient *redis.ClusterClient

func initRedis() {
    redisHost := os.Getenv("REDIS_HOST")
    if redisHost == "" {
        redisHost = "redis-cluster.redis.svc.cluster.local"
    }
    
    redisPort := os.Getenv("REDIS_PORT")
    if redisPort == "" {
        redisPort = "6379"
    }
    
    redisClient = redis.NewClusterClient(&redis.ClusterOptions{
        Addrs: []string{fmt.Sprintf("%s:%s", redisHost, redisPort)},
        MaxRetries:      3,
        DialTimeout:     5 * time.Second,
        ReadTimeout:     3 * time.Second,
        WriteTimeout:    3 * time.Second,
        PoolSize:        10,
        MinIdleConns:    5,
    })
    
    // Verificar conexión
    if err := redisClient.Ping(context.Background()).Err(); err != nil {
        log.Fatalf("❌ Error conectando a Redis: %v", err)
    }
}

func main() {
    godotenv.Load()
    initRedis()
    
    r := gin.Default()
    
    // Rutas
    r.GET("/cache/:key", getCache)
    r.POST("/cache", setCache)
    r.DELETE("/cache/:key", deleteCache)
    r.GET("/health", healthCheck)
    
    r.Run(":8080")
}
```

### **5. C# / .NET**

#### **Instalación de paquetes**
```bash
dotnet add package StackExchange.Redis
```

#### **Código de conexión**
```csharp
// RedisClient.cs
using StackExchange.Redis;
using System;
using System.Threading.Tasks;

public class RedisClusterClient
{
    private ConnectionMultiplexer _redis;
    private IDatabase _database;
    
    public async Task<bool> ConnectAsync()
    {
        try
        {
            var configuration = ConfigurationOptions.Parse("redis-cluster.redis.svc.cluster.local:6379");
            configuration.AbortOnConnectFail = false;
            
            _redis = await ConnectionMultiplexer.ConnectAsync(configuration);
            _database = _redis.GetDatabase();
            
            // Verificar conexión
            await _database.PingAsync();
            Console.WriteLine("✅ Conectado a Redis Cluster");
            return true;
        }
        catch (Exception ex)
        {
            Console.WriteLine($"❌ Error conectando a Redis: {ex.Message}");
            return false;
        }
    }
    
    public async Task<string> GetAsync(string key)
    {
        return await _database.StringGetAsync(key);
    }
    
    public async Task<bool> SetAsync(string key, string value)
    {
        return await _database.StringSetAsync(key, value);
    }
    
    public async Task<bool> DeleteAsync(string key)
    {
        return await _database.KeyDeleteAsync(key);
    }
}
```

#### **Uso con ASP.NET Core**
```csharp
// Startup.cs
public void ConfigureServices(IServiceCollection services)
{
    services.AddSingleton<RedisClusterClient>();
    services.AddControllers();
}

// CacheController.cs
[ApiController]
[Route("api/[controller]")]
public class CacheController : ControllerBase
{
    private readonly RedisClusterClient _redis;
    
    public CacheController(RedisClusterClient redis)
    {
        _redis = redis;
    }
    
    [HttpGet("{key}")]
    public async Task<IActionResult> Get(string key)
    {
        try
        {
            var value = await _redis.GetAsync(key);
            return Ok(new { key, value });
        }
        catch (Exception ex)
        {
            return StatusCode(500, new { error = ex.Message });
        }
    }
    
    [HttpPost]
    public async Task<IActionResult> Set([FromBody] CacheRequest request)
    {
        try
        {
            await _redis.SetAsync(request.Key, request.Value);
            return Ok(new { success = true, key = request.Key, value = request.Value });
        }
        catch (Exception ex)
        {
            return StatusCode(500, new { error = ex.Message });
        }
    }
}
```

## 🔧 Configuración de Kubernetes

### **1. Configurar Ingress (Acceso Externo)**

```yaml
# ingress.yaml
apiVersion: networking.k8s.io/v1
kind: Ingress
metadata:
  name: redis-ingress
  namespace: redis
  annotations:
    nginx.ingress.kubernetes.io/rewrite-target: /
spec:
  rules:
  - host: redis.yourdomain.com
    http:
      paths:
      - path: /
        pathType: Prefix
        backend:
          service:
            name: redis-cluster
            port:
              number: 6379
```

### **2. Configurar Service para Acceso Externo**

```yaml
# redis-external-service.yaml
apiVersion: v1
kind: Service
metadata:
  name: redis-cluster-external
  namespace: redis
spec:
  type: LoadBalancer
  ports:
  - port: 6379
    targetPort: 6379
    protocol: TCP
  selector:
    app.kubernetes.io/name: redis
```

### **3. Configurar DNS Interno**

```yaml
# redis-dns.yaml
apiVersion: v1
kind: ConfigMap
metadata:
  name: redis-dns-config
  namespace: redis
data:
  redis-host: "redis-cluster.redis.svc.cluster.local"
  redis-port: "6379"
```

## 📊 Monitoreo de Conexiones

### **Verificar Conexiones Activas**

```bash
# Ver conexiones a Redis
kubectl exec -n redis deployment/redis-cluster -- redis-cli info clients

# Ver información del cluster
kubectl exec -n redis deployment/redis-cluster -- redis-cli cluster nodes

# Ver métricas de Redis
kubectl exec -n redis deployment/redis-cluster -- redis-cli info stats
```

### **Logs de Conexión**

```bash
# Ver logs de Redis
kubectl logs -n redis -l app.kubernetes.io/name=redis

# Ver logs de tu aplicación
kubectl logs -n default -l app=your-app
```

## 🚨 Troubleshooting

### **Problemas Comunes**

#### **1. Error de conexión**
```bash
# Verificar que Redis esté ejecutándose
kubectl get pods -n redis

# Verificar servicios
kubectl get svc -n redis

# Verificar conectividad
kubectl exec -n redis deployment/redis-cluster -- redis-cli ping
```

#### **2. Error de DNS**
```bash
# Verificar DNS interno
kubectl exec -n default deployment/your-app -- nslookup redis-cluster.redis.svc.cluster.local

# Verificar conectividad de red
kubectl exec -n default deployment/your-app -- telnet redis-cluster.redis.svc.cluster.local 6379
```

#### **3. Error de autenticación**
```bash
# Verificar configuración de Redis
kubectl exec -n redis deployment/redis-cluster -- redis-cli config get requirepass
```

## 📚 Ejemplos de Uso Avanzado

### **1. Caché con TTL**
```javascript
// Node.js
await redis.setex('user:123', 3600, JSON.stringify(userData)); // TTL: 1 hora
```

### **2. Operaciones de Lista**
```python
# Python
redis_client.lpush('queue:emails', email_data)
email = redis_client.rpop('queue:emails')
```

### **3. Operaciones de Set**
```java
// Java
redisTemplate.opsForSet().add("tags", "redis", "cluster", "aks");
Set<Object> tags = redisTemplate.opsForSet().members("tags");
```

### **4. Operaciones de Hash**
```csharp
// C#
await database.HashSetAsync("user:123", new HashEntry[] {
    new HashEntry("name", "John Doe"),
    new HashEntry("email", "john@example.com")
});
```

## 🎯 Próximos Pasos

1. **Configurar tu aplicación** con los ejemplos de código
2. **Desplegar en Kubernetes** con la configuración de Redis
3. **Configurar monitoreo** para verificar conexiones
4. **Implementar patrones avanzados** como caché distribuido

¡Tu backend ya puede conectarse a Redis Cluster en AKS! 🚀
