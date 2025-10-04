from flask import Flask, request, jsonify
from rediscluster import RedisCluster
import json
import os
from datetime import datetime

app = Flask(__name__)

# Configuración de Redis Cluster
startup_nodes = [
    {
        "host": os.getenv('REDIS_HOST', 'redis-cluster.redis.svc.cluster.local'),
        "port": os.getenv('REDIS_PORT', '6379')
    }
]

# Inicializar cliente Redis
try:
    redis_client = RedisCluster(
        startup_nodes=startup_nodes,
        decode_responses=True,
        skip_full_coverage_check=True,
        health_check_interval=30
    )
    # Verificar conexión
    redis_client.ping()
    print("✅ Conectado a Redis Cluster")
except Exception as e:
    print(f"❌ Error conectando a Redis: {e}")
    redis_client = None

@app.before_request
def before_request():
    if redis_client is None:
        return jsonify({"error": "Redis no disponible"}), 500

# Rutas de caché
@app.route('/cache/<key>', methods=['GET'])
def get_cache(key):
    try:
        value = redis_client.get(key)
        if value is None:
            return jsonify({"error": "Clave no encontrada"}), 404
        return jsonify({"key": key, "value": value})
    except Exception as e:
        return jsonify({"error": str(e)}), 500

@app.route('/cache', methods=['POST'])
def set_cache():
    try:
        data = request.get_json()
        key = data.get('key')
        value = data.get('value')
        ttl = data.get('ttl')
        
        if not key or value is None:
            return jsonify({"error": "key y value son requeridos"}), 400
        
        if ttl:
            redis_client.setex(key, ttl, value)
        else:
            redis_client.set(key, value)
        
        return jsonify({"success": True, "key": key, "value": value, "ttl": ttl})
    except Exception as e:
        return jsonify({"error": str(e)}), 500

@app.route('/cache/<key>', methods=['DELETE'])
def delete_cache(key):
    try:
        result = redis_client.delete(key)
        if result == 0:
            return jsonify({"error": "Clave no encontrada"}), 404
        return jsonify({"success": True, "key": key})
    except Exception as e:
        return jsonify({"error": str(e)}), 500

# Rutas de sesión
@app.route('/session', methods=['POST'])
def create_session():
    try:
        data = request.get_json()
        user_id = data.get('userId')
        session_data = data.get('sessionData')
        
        if not user_id or not session_data:
            return jsonify({"error": "userId y sessionData son requeridos"}), 400
        
        session_key = f"session:{user_id}"
        redis_client.setex(session_key, 3600, json.dumps(session_data))  # TTL: 1 hora
        
        return jsonify({"success": True, "userId": user_id, "sessionKey": session_key})
    except Exception as e:
        return jsonify({"error": str(e)}), 500

@app.route('/session/<user_id>', methods=['GET'])
def get_session(user_id):
    try:
        session_key = f"session:{user_id}"
        session_data = redis_client.get(session_key)
        
        if session_data is None:
            return jsonify({"error": "Sesión no encontrada"}), 404
        
        return jsonify({"userId": user_id, "sessionData": json.loads(session_data)})
    except Exception as e:
        return jsonify({"error": str(e)}), 500

# Rutas de cola
@app.route('/queue/<queue_name>', methods=['POST'])
def add_to_queue(queue_name):
    try:
        data = request.get_json()
        queue_key = f"queue:{queue_name}"
        
        redis_client.lpush(queue_key, json.dumps(data))
        
        return jsonify({"success": True, "queueName": queue_name, "data": data})
    except Exception as e:
        return jsonify({"error": str(e)}), 500

@app.route('/queue/<queue_name>', methods=['GET'])
def get_from_queue(queue_name):
    try:
        queue_key = f"queue:{queue_name}"
        data = redis_client.rpop(queue_key)
        
        if data is None:
            return jsonify({"error": "Cola vacía"}), 404
        
        return jsonify({"queueName": queue_name, "data": json.loads(data)})
    except Exception as e:
        return jsonify({"error": str(e)}), 500

# Ruta de salud
@app.route('/health', methods=['GET'])
def health_check():
    try:
        redis_status = redis_client.ping()
        cluster_info = redis_client.cluster_nodes()
        
        return jsonify({
            "status": "healthy",
            "redis": "connected" if redis_status else "disconnected",
            "cluster": {
                "nodes": len(cluster_info.split('\n')) - 1
            },
            "timestamp": datetime.now().isoformat()
        })
    except Exception as e:
        return jsonify({
            "status": "unhealthy",
            "error": str(e),
            "timestamp": datetime.now().isoformat()
        }), 500

# Ruta de información del cluster
@app.route('/cluster/info', methods=['GET'])
def cluster_info():
    try:
        nodes = redis_client.cluster_nodes()
        info = redis_client.cluster_info()
        
        # Parsear nodos
        node_list = []
        for line in nodes.split('\n'):
            if line.strip():
                parts = line.split(' ')
                if len(parts) >= 8:
                    node_list.append({
                        "id": parts[0],
                        "address": parts[1],
                        "flags": parts[2],
                        "master": parts[3],
                        "ping": parts[4],
                        "pong": parts[5],
                        "epoch": parts[6],
                        "state": parts[7]
                    })
        
        # Parsear información del cluster
        cluster_info_dict = {}
        for line in info.split('\n'):
            if ':' in line:
                key, value = line.split(':', 1)
                cluster_info_dict[key.strip()] = value.strip()
        
        return jsonify({
            "nodes": node_list,
            "info": cluster_info_dict
        })
    except Exception as e:
        return jsonify({"error": str(e)}), 500

# Manejo de errores
@app.errorhandler(404)
def not_found(error):
    return jsonify({"error": "Endpoint no encontrado"}), 404

@app.errorhandler(500)
def internal_error(error):
    return jsonify({"error": "Error interno del servidor"}), 500

if __name__ == '__main__':
    port = int(os.getenv('PORT', 5000))
    app.run(host='0.0.0.0', port=port, debug=True)
