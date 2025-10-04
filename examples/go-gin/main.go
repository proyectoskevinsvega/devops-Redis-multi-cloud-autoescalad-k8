package main

import (
	"context"
	"encoding/json"
	"fmt"
	"log"
	"net/http"
	"os"
	"time"

	"github.com/gin-gonic/gin"
	"github.com/go-redis/redis/v8"
	"github.com/joho/godotenv"
	"github.com/sirupsen/logrus"
)

// RedisClient representa el cliente de Redis
type RedisClient struct {
	client *redis.ClusterClient
	ctx    context.Context
}

// CacheRequest representa una petición de caché
type CacheRequest struct {
	Key   string      `json:"key" binding:"required"`
	Value interface{} `json:"value" binding:"required"`
	TTL   int         `json:"ttl,omitempty"`
}

// SessionRequest representa una petición de sesión
type SessionRequest struct {
	UserID      string                 `json:"userId" binding:"required"`
	SessionData map[string]interface{} `json:"sessionData" binding:"required"`
}

// QueueRequest representa una petición de cola
type QueueRequest struct {
	Data interface{} `json:"data" binding:"required"`
}

// HealthResponse representa la respuesta de salud
type HealthResponse struct {
	Status    string                 `json:"status"`
	Redis     string                 `json:"redis"`
	Cluster   map[string]interface{} `json:"cluster"`
	Timestamp string                 `json:"timestamp"`
}

// ClusterInfoResponse representa la información del cluster
type ClusterInfoResponse struct {
	Nodes []map[string]interface{} `json:"nodes"`
	Info  map[string]string        `json:"info"`
}

var redisClient *RedisClient

func main() {
	// Cargar variables de entorno
	if err := godotenv.Load(); err != nil {
		logrus.Warn("No se pudo cargar archivo .env")
	}

	// Inicializar Redis
	initRedis()

	// Configurar Gin
	if os.Getenv("GIN_MODE") == "release" {
		gin.SetMode(gin.ReleaseMode)
	}

	r := gin.Default()

	// Middleware
	r.Use(gin.Logger())
	r.Use(gin.Recovery())
	r.Use(corsMiddleware())

	// Rutas de caché
	cache := r.Group("/cache")
	{
		cache.GET("/:key", getCache)
		cache.POST("", setCache)
		cache.DELETE("/:key", deleteCache)
	}

	// Rutas de sesión
	session := r.Group("/session")
	{
		session.POST("", createSession)
		session.GET("/:userId", getSession)
	}

	// Rutas de cola
	queue := r.Group("/queue")
	{
		queue.POST("/:queueName", addToQueue)
		queue.GET("/:queueName", getFromQueue)
	}

	// Rutas de sistema
	r.GET("/health", healthCheck)
	r.GET("/cluster/info", clusterInfo)

	// Iniciar servidor
	port := os.Getenv("PORT")
	if port == "" {
		port = "8080"
	}

	logrus.Infof("🚀 Servidor ejecutándose en puerto %s", port)
	logrus.Infof("📊 Redis Cluster: %s:%s", os.Getenv("REDIS_HOST"), os.Getenv("REDIS_PORT"))

	if err := r.Run(":" + port); err != nil {
		log.Fatal(err)
	}
}

// initRedis inicializa la conexión a Redis Cluster
func initRedis() {
	redisHost := os.Getenv("REDIS_HOST")
	if redisHost == "" {
		redisHost = "redis-cluster.redis.svc.cluster.local"
	}

	redisPort := os.Getenv("REDIS_PORT")
	if redisPort == "" {
		redisPort = "6379"
	}

	// Configurar cliente Redis Cluster
	rdb := redis.NewClusterClient(&redis.ClusterOptions{
		Addrs: []string{fmt.Sprintf("%s:%s", redisHost, redisPort)},
		// Configuración adicional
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

	redisClient = &RedisClient{
		client: rdb,
		ctx:    context.Background(),
	}

	// Verificar conexión
	if err := redisClient.client.Ping(redisClient.ctx).Err(); err != nil {
		logrus.Fatalf("❌ Error conectando a Redis: %v", err)
	}

	logrus.Info("✅ Conectado a Redis Cluster")
}

// corsMiddleware configura CORS
func corsMiddleware() gin.HandlerFunc {
	return func(c *gin.Context) {
		c.Header("Access-Control-Allow-Origin", "*")
		c.Header("Access-Control-Allow-Methods", "GET, POST, PUT, DELETE, OPTIONS")
		c.Header("Access-Control-Allow-Headers", "Content-Type, Authorization")

		if c.Request.Method == "OPTIONS" {
			c.AbortWithStatus(204)
			return
		}

		c.Next()
	}
}

// getCache obtiene un valor del caché
func getCache(c *gin.Context) {
	key := c.Param("key")

	val, err := redisClient.client.Get(redisClient.ctx, key).Result()
	if err != nil {
		if err == redis.Nil {
			c.JSON(http.StatusNotFound, gin.H{"error": "Clave no encontrada"})
			return
		}
		c.JSON(http.StatusInternalServerError, gin.H{"error": err.Error()})
		return
	}

	c.JSON(http.StatusOK, gin.H{
		"key":   key,
		"value": val,
	})
}

// setCache establece un valor en el caché
func setCache(c *gin.Context) {
	var req CacheRequest
	if err := c.ShouldBindJSON(&req); err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": err.Error()})
		return
	}

	value, err := json.Marshal(req.Value)
	if err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": "Error serializando valor"})
		return
	}

	if req.TTL > 0 {
		err = redisClient.client.SetEX(redisClient.ctx, req.Key, value, time.Duration(req.TTL)*time.Second).Err()
	} else {
		err = redisClient.client.Set(redisClient.ctx, req.Key, value, 0).Err()
	}

	if err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": err.Error()})
		return
	}

	c.JSON(http.StatusOK, gin.H{
		"success": true,
		"key":     req.Key,
		"value":   req.Value,
		"ttl":     req.TTL,
	})
}

// deleteCache elimina un valor del caché
func deleteCache(c *gin.Context) {
	key := c.Param("key")

	result, err := redisClient.client.Del(redisClient.ctx, key).Result()
	if err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": err.Error()})
		return
	}

	if result == 0 {
		c.JSON(http.StatusNotFound, gin.H{"error": "Clave no encontrada"})
		return
	}

	c.JSON(http.StatusOK, gin.H{
		"success": true,
		"key":     key,
	})
}

// createSession crea una sesión
func createSession(c *gin.Context) {
	var req SessionRequest
	if err := c.ShouldBindJSON(&req); err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": err.Error()})
		return
	}

	sessionKey := fmt.Sprintf("session:%s", req.UserID)
	sessionData, err := json.Marshal(req.SessionData)
	if err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": "Error serializando datos de sesión"})
		return
	}

	// TTL de 1 hora
	err = redisClient.client.SetEX(redisClient.ctx, sessionKey, sessionData, time.Hour).Err()
	if err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": err.Error()})
		return
	}

	c.JSON(http.StatusOK, gin.H{
		"success":    true,
		"userId":     req.UserID,
		"sessionKey": sessionKey,
	})
}

// getSession obtiene una sesión
func getSession(c *gin.Context) {
	userID := c.Param("userId")
	sessionKey := fmt.Sprintf("session:%s", userID)

	sessionData, err := redisClient.client.Get(redisClient.ctx, sessionKey).Result()
	if err != nil {
		if err == redis.Nil {
			c.JSON(http.StatusNotFound, gin.H{"error": "Sesión no encontrada"})
			return
		}
		c.JSON(http.StatusInternalServerError, gin.H{"error": err.Error()})
		return
	}

	var data map[string]interface{}
	if err := json.Unmarshal([]byte(sessionData), &data); err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": "Error deserializando datos de sesión"})
		return
	}

	c.JSON(http.StatusOK, gin.H{
		"userId":      userID,
		"sessionData": data,
	})
}

// addToQueue agrega un elemento a la cola
func addToQueue(c *gin.Context) {
	queueName := c.Param("queueName")
	var req QueueRequest
	if err := c.ShouldBindJSON(&req); err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": err.Error()})
		return
	}

	queueKey := fmt.Sprintf("queue:%s", queueName)
	data, err := json.Marshal(req.Data)
	if err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": "Error serializando datos"})
		return
	}

	err = redisClient.client.LPush(redisClient.ctx, queueKey, data).Err()
	if err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": err.Error()})
		return
	}

	c.JSON(http.StatusOK, gin.H{
		"success":   true,
		"queueName": queueName,
		"data":      req.Data,
	})
}

// getFromQueue obtiene un elemento de la cola
func getFromQueue(c *gin.Context) {
	queueName := c.Param("queueName")
	queueKey := fmt.Sprintf("queue:%s", queueName)

	data, err := redisClient.client.RPop(redisClient.ctx, queueKey).Result()
	if err != nil {
		if err == redis.Nil {
			c.JSON(http.StatusNotFound, gin.H{"error": "Cola vacía"})
			return
		}
		c.JSON(http.StatusInternalServerError, gin.H{"error": err.Error()})
		return
	}

	var result interface{}
	if err := json.Unmarshal([]byte(data), &result); err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": "Error deserializando datos"})
		return
	}

	c.JSON(http.StatusOK, gin.H{
		"queueName": queueName,
		"data":      result,
	})
}

// healthCheck verifica el estado del sistema
func healthCheck(c *gin.Context) {
	// Verificar Redis
	redisStatus := "connected"
	if err := redisClient.client.Ping(redisClient.ctx).Err(); err != nil {
		redisStatus = "disconnected"
	}

	// Obtener información del cluster
	clusterInfo := make(map[string]interface{})
	if redisStatus == "connected" {
		// Obtener información básica del cluster
		info, err := redisClient.client.ClusterInfo(redisClient.ctx).Result()
		if err == nil {
			clusterInfo["info"] = info
		}

		// Obtener nodos del cluster
		nodes, err := redisClient.client.ClusterNodes(redisClient.ctx).Result()
		if err == nil {
			clusterInfo["nodes"] = len(nodes)
		}
	}

	response := HealthResponse{
		Status:    "healthy",
		Redis:     redisStatus,
		Cluster:   clusterInfo,
		Timestamp: time.Now().Format(time.RFC3339),
	}

	if redisStatus == "disconnected" {
		response.Status = "unhealthy"
		c.JSON(http.StatusServiceUnavailable, response)
		return
	}

	c.JSON(http.StatusOK, response)
}

// clusterInfo obtiene información detallada del cluster
func clusterInfo(c *gin.Context) {
	// Obtener nodos del cluster
	nodes, err := redisClient.client.ClusterNodes(redisClient.ctx).Result()
	if err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": err.Error()})
		return
	}

	// Parsear nodos
	nodeList := make([]map[string]interface{}, 0)
	for _, node := range nodes {
		parts := splitString(node, " ")
		if len(parts) >= 8 {
			nodeInfo := map[string]interface{}{
				"id":      parts[0],
				"address": parts[1],
				"flags":   parts[2],
				"master":  parts[3],
				"ping":    parts[4],
				"pong":    parts[5],
				"epoch":   parts[6],
				"state":   parts[7],
			}
			nodeList = append(nodeList, nodeInfo)
		}
	}

	// Obtener información del cluster
	info, err := redisClient.client.ClusterInfo(redisClient.ctx).Result()
	if err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": err.Error()})
		return
	}

	// Parsear información
	infoMap := make(map[string]string)
	lines := splitString(info, "\n")
	for _, line := range lines {
		if line != "" && contains(line, ":") {
			parts := splitString(line, ":")
			if len(parts) >= 2 {
				infoMap[parts[0]] = parts[1]
			}
		}
	}

	response := ClusterInfoResponse{
		Nodes: nodeList,
		Info:  infoMap,
	}

	c.JSON(http.StatusOK, response)
}

// splitString divide una cadena por un separador
func splitString(s, sep string) []string {
	result := make([]string, 0)
	start := 0
	for i := 0; i < len(s); i++ {
		if i+len(sep) <= len(s) && s[i:i+len(sep)] == sep {
			result = append(result, s[start:i])
			start = i + len(sep)
			i += len(sep) - 1
		}
	}
	if start < len(s) {
		result = append(result, s[start:])
	}
	return result
}

// contains verifica si una cadena contiene otra
func contains(s, substr string) bool {
	return len(s) >= len(substr) && s[:len(substr)] == substr
}
