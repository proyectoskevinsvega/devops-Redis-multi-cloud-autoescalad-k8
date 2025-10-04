package com.example.controller;

import com.example.service.RedisService;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

import java.util.HashMap;
import java.util.Map;
import java.util.concurrent.TimeUnit;

@RestController
@RequestMapping("/api/cache")
public class CacheController {

    @Autowired
    private RedisService redisService;

    @GetMapping("/{key}")
    public ResponseEntity<Map<String, Object>> getCache(@PathVariable String key) {
        try {
            Object value = redisService.get(key);
            if (value == null) {
                return ResponseEntity.notFound().build();
            }
            
            Map<String, Object> response = new HashMap<>();
            response.put("key", key);
            response.put("value", value);
            return ResponseEntity.ok(response);
        } catch (Exception e) {
            Map<String, Object> error = new HashMap<>();
            error.put("error", e.getMessage());
            return ResponseEntity.status(500).body(error);
        }
    }

    @PostMapping
    public ResponseEntity<Map<String, Object>> setCache(@RequestBody Map<String, Object> data) {
        try {
            String key = (String) data.get("key");
            Object value = data.get("value");
            Integer ttl = (Integer) data.get("ttl");
            
            if (key == null || value == null) {
                Map<String, Object> error = new HashMap<>();
                error.put("error", "key y value son requeridos");
                return ResponseEntity.badRequest().body(error);
            }
            
            if (ttl != null) {
                redisService.set(key, value, ttl, TimeUnit.SECONDS);
            } else {
                redisService.set(key, value);
            }
            
            Map<String, Object> response = new HashMap<>();
            response.put("success", true);
            response.put("key", key);
            response.put("value", value);
            response.put("ttl", ttl);
            return ResponseEntity.ok(response);
        } catch (Exception e) {
            Map<String, Object> error = new HashMap<>();
            error.put("error", e.getMessage());
            return ResponseEntity.status(500).body(error);
        }
    }

    @DeleteMapping("/{key}")
    public ResponseEntity<Map<String, Object>> deleteCache(@PathVariable String key) {
        try {
            if (!redisService.exists(key)) {
                return ResponseEntity.notFound().build();
            }
            
            redisService.delete(key);
            
            Map<String, Object> response = new HashMap<>();
            response.put("success", true);
            response.put("key", key);
            return ResponseEntity.ok(response);
        } catch (Exception e) {
            Map<String, Object> error = new HashMap<>();
            error.put("error", e.getMessage());
            return ResponseEntity.status(500).body(error);
        }
    }
}
