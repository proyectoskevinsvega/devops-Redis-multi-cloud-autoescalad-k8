const express = require('express');
const cors = require('cors');
const helmet = require('helmet');
const Redis = require('ioredis');
require('dotenv').config();

const app = express();
const port = process.env.PORT || 3000;

// Middleware
app.use(helmet());
app.use(cors());
app.use(express.json());

// Configuración de Redis Cluster
const redis = new Redis.Cluster([
  {
    host: process.env.REDIS_HOST || 'redis-cluster.redis.svc.cluster.local',
    port: process.env.REDIS_PORT || 6379,
  }
], {
  redisOptions: {
    // Configuración adicional
  },
  enableReadyCheck: false,
  maxRetriesPerRequest: null,
});

// Middleware para Redis
app.use(async (req, res, next) => {
  try {
    req.redis = redis;
    next();
  } catch (error) {
    res.status(500).json({ error: 'Error de conexión a Redis' });
  }
});

// Rutas de caché
app.get('/cache/:key', async (req, res) => {
  try {
    const { key } = req.params;
    const value = await req.redis.get(key);
    
    if (value === null) {
      return res.status(404).json({ error: 'Clave no encontrada' });
    }
    
    res.json({ key, value });
  } catch (error) {
    res.status(500).json({ error: error.message });
  }
});

app.post('/cache', async (req, res) => {
  try {
    const { key, value, ttl } = req.body;
    
    if (!key || value === undefined) {
      return res.status(400).json({ error: 'key y value son requeridos' });
    }
    
    if (ttl) {
      await req.redis.setex(key, ttl, value);
    } else {
      await req.redis.set(key, value);
    }
    
    res.json({ success: true, key, value, ttl });
  } catch (error) {
    res.status(500).json({ error: error.message });
  }
});

app.delete('/cache/:key', async (req, res) => {
  try {
    const { key } = req.params;
    const result = await req.redis.del(key);
    
    if (result === 0) {
      return res.status(404).json({ error: 'Clave no encontrada' });
    }
    
    res.json({ success: true, key });
  } catch (error) {
    res.status(500).json({ error: error.message });
  }
});

// Rutas de sesión
app.post('/session', async (req, res) => {
  try {
    const { userId, sessionData } = req.body;
    const sessionKey = `session:${userId}`;
    
    await req.redis.setex(sessionKey, 3600, JSON.stringify(sessionData)); // TTL: 1 hora
    
    res.json({ success: true, userId, sessionKey });
  } catch (error) {
    res.status(500).json({ error: error.message });
  }
});

app.get('/session/:userId', async (req, res) => {
  try {
    const { userId } = req.params;
    const sessionKey = `session:${userId}`;
    const sessionData = await req.redis.get(sessionKey);
    
    if (sessionData === null) {
      return res.status(404).json({ error: 'Sesión no encontrada' });
    }
    
    res.json({ userId, sessionData: JSON.parse(sessionData) });
  } catch (error) {
    res.status(500).json({ error: error.message });
  }
});

// Rutas de cola
app.post('/queue/:queueName', async (req, res) => {
  try {
    const { queueName } = req.params;
    const { data } = req.body;
    const queueKey = `queue:${queueName}`;
    
    await req.redis.lpush(queueKey, JSON.stringify(data));
    
    res.json({ success: true, queueName, data });
  } catch (error) {
    res.status(500).json({ error: error.message });
  }
});

app.get('/queue/:queueName', async (req, res) => {
  try {
    const { queueName } = req.params;
    const queueKey = `queue:${queueName}`;
    const data = await req.redis.rpop(queueKey);
    
    if (data === null) {
      return res.status(404).json({ error: 'Cola vacía' });
    }
    
    res.json({ queueName, data: JSON.parse(data) });
  } catch (error) {
    res.status(500).json({ error: error.message });
  }
});

// Ruta de salud
app.get('/health', async (req, res) => {
  try {
    const redisStatus = await req.redis.ping();
    const clusterInfo = await req.redis.cluster('nodes');
    
    res.json({
      status: 'healthy',
      redis: redisStatus === 'PONG' ? 'connected' : 'disconnected',
      cluster: {
        nodes: clusterInfo.split('\n').length - 1
      },
      timestamp: new Date().toISOString()
    });
  } catch (error) {
    res.status(500).json({
      status: 'unhealthy',
      error: error.message,
      timestamp: new Date().toISOString()
    });
  }
});

// Ruta de información del cluster
app.get('/cluster/info', async (req, res) => {
  try {
    const nodes = await req.redis.cluster('nodes');
    const info = await req.redis.cluster('info');
    
    res.json({
      nodes: nodes.split('\n').filter(line => line.trim()).map(line => {
        const parts = line.split(' ');
        return {
          id: parts[0],
          address: parts[1],
          flags: parts[2],
          master: parts[3],
          ping: parts[4],
          pong: parts[5],
          epoch: parts[6],
          state: parts[7]
        };
      }),
      info: info.split('\n').reduce((acc, line) => {
        const [key, value] = line.split(':');
        if (key && value) {
          acc[key.trim()] = value.trim();
        }
        return acc;
      }, {})
    });
  } catch (error) {
    res.status(500).json({ error: error.message });
  }
});

// Manejo de errores
app.use((err, req, res, next) => {
  console.error(err.stack);
  res.status(500).json({ error: 'Error interno del servidor' });
});

// Iniciar servidor
app.listen(port, () => {
  console.log(`🚀 Servidor ejecutándose en puerto ${port}`);
  console.log(`📊 Redis Cluster: ${process.env.REDIS_HOST || 'redis-cluster.redis.svc.cluster.local'}:${process.env.REDIS_PORT || 6379}`);
});

module.exports = app;
