# Docker Setup for Zokyo Application

This project is fully dockerized with an optimized, minimal-size container configuration designed for Kubernetes deployment.

## Container Size

The final production container is **extremely small**:
- **Compressed**: ~30-45 MB
- **Uncompressed**: ~60-80 MB

This is achieved through:
- Multi-stage build (build artifacts discarded)
- nginx:alpine base (minimal footprint)
- Optimized layer caching
- Comprehensive .dockerignore

## Quick Start

### 1. Build the Image

```bash
docker build -t zokyo-app .
```

### 2. Run with Docker CLI

```bash
docker run -d \
  --name zokyo-app \
  -p 3005:80 \
  -e MDAPI_URL="https://your-backend-api.com/api" \
  -e API_KEY="your-openai-key" \
  -e CLAUDE_API_KEY="your-anthropic-key" \
  zokyo-app
```

## Configuration

### Environment Variables

| Variable | Description | Required | Default |
|----------|-------------|----------|---------|
| `MDAPI_URL` | Backend API URL | Yes | `https://example.com/api` |
| `API_KEY` | OpenAI API Key | No | `openai-key-here` |
| `CLAUDE_API_KEY` | Anthropic API Key | No | `anthropic-ai-key` |

These variables are injected into `config.js` at container startup.

## Docker Commands

### Build
```bash
# Standard build
docker build -t zokyo-app .

# Build with build args (if needed)
docker build --build-arg NODE_ENV=production -t zokyo-app .

# No cache build
docker build --no-cache -t zokyo-app .

# Tag for registry
docker tag zokyo-app:latest your-registry/zokyo-app:latest
docker tag zokyo-app:latest your-registry/zokyo-app:v1.0.0
```

### Run
```bash
# Run detached
docker run -d -p 3005:80 --name zokyo-app zokyo-app

# Run with environment file
docker run -d -p 3005:80 --env-file .env --name zokyo-app zokyo-app

# Run with custom port
docker run -d -p 8080:80 --name zokyo-app zokyo-app
```

### Manage
```bash
# View logs
docker logs zokyo-app
docker logs -f zokyo-app  # Follow logs

# Stop container
docker stop zokyo-app

# Start container
docker start zokyo-app

# Restart container
docker restart zokyo-app

# Remove container
docker rm -f zokyo-app

# Check health
docker inspect --format='{{.State.Health.Status}}' zokyo-app
```

### Inspect
```bash
# Check image size
docker images zokyo-app

# View container details
docker inspect zokyo-app

# Execute commands in running container
docker exec -it zokyo-app sh

# View nginx logs
docker exec zokyo-app cat /var/log/nginx/access.log
docker exec zokyo-app cat /var/log/nginx/error.log
```

## Kubernetes Deployment

### Prerequisites
- Container registry (Docker Hub, GCR, ECR, etc.)
- Kubernetes cluster access
- kubectl configured

### 1. Push Image to Registry

```bash
# Login to your registry
docker login your-registry.com

# Tag the image
docker tag zokyo-app:latest your-registry/zokyo-app:v1.0.0

# Push to registry
docker push your-registry/zokyo-app:v1.0.0
```

### 2. Basic Deployment

Create `k8s/deployment.yaml`:
```yaml
apiVersion: apps/v1
kind: Deployment
metadata:
  name: zokyo-app
  labels:
    app: zokyo
spec:
  replicas: 3
  selector:
    matchLabels:
      app: zokyo
  template:
    metadata:
      labels:
        app: zokyo
    spec:
      containers:
      - name: zokyo-app
        image: your-registry/zokyo-app:v1.0.0
        ports:
        - containerPort: 80
          name: http
        env:
        - name: MDAPI_URL
          valueFrom:
            configMapKeyRef:
              name: zokyo-config
              key: mdapi-url
        - name: API_KEY
          valueFrom:
            secretKeyRef:
              name: zokyo-secrets
              key: openai-api-key
        - name: CLAUDE_API_KEY
          valueFrom:
            secretKeyRef:
              name: zokyo-secrets
              key: claude-api-key
        resources:
          requests:
            memory: "64Mi"
            cpu: "100m"
          limits:
            memory: "128Mi"
            cpu: "500m"
        livenessProbe:
          httpGet:
            path: /health
            port: 80
          initialDelaySeconds: 10
          periodSeconds: 30
        readinessProbe:
          httpGet:
            path: /health
            port: 80
          initialDelaySeconds: 5
          periodSeconds: 10
```

### 3. Service Configuration

Create `k8s/service.yaml`:
```yaml
apiVersion: v1
kind: Service
metadata:
  name: zokyo-service
spec:
  selector:
    app: zokyo
  ports:
  - protocol: TCP
    port: 80
    targetPort: 80
    name: http
  type: ClusterIP
```

### 4. ConfigMap and Secrets

Create `k8s/configmap.yaml`:
```yaml
apiVersion: v1
kind: ConfigMap
metadata:
  name: zokyo-config
data:
  mdapi-url: "https://your-backend-api.com/api"
```

Create secrets:
```bash
# Create secrets from literals
kubectl create secret generic zokyo-secrets \
  --from-literal=openai-api-key=your-openai-key \
  --from-literal=claude-api-key=your-claude-key

# Or from file
kubectl create secret generic zokyo-secrets \
  --from-env-file=.env.production
```

### 5. Ingress (Optional)

Create `k8s/ingress.yaml`:
```yaml
apiVersion: networking.k8s.io/v1
kind: Ingress
metadata:
  name: zokyo-ingress
  annotations:
    kubernetes.io/ingress.class: nginx
    cert-manager.io/cluster-issuer: letsencrypt-prod
spec:
  tls:
  - hosts:
    - zokyo.yourdomain.com
    secretName: zokyo-tls
  rules:
  - host: zokyo.yourdomain.com
    http:
      paths:
      - path: /
        pathType: Prefix
        backend:
          service:
            name: zokyo-service
            port:
              number: 80
```

### 6. Deploy to Kubernetes

```bash
# Apply all configurations
kubectl apply -f k8s/

# Or apply individually
kubectl apply -f k8s/configmap.yaml
kubectl apply -f k8s/deployment.yaml
kubectl apply -f k8s/service.yaml
kubectl apply -f k8s/ingress.yaml

# Check deployment status
kubectl get deployments
kubectl get pods
kubectl get services

# View logs
kubectl logs -f deployment/zokyo-app

# Scale deployment
kubectl scale deployment zokyo-app --replicas=5
```

### 7. Rolling Updates

```bash
# Update image
kubectl set image deployment/zokyo-app zokyo-app=your-registry/zokyo-app:v1.1.0

# Check rollout status
kubectl rollout status deployment/zokyo-app

# Rollback if needed
kubectl rollout undo deployment/zokyo-app
```

## Architecture

### Multi-Stage Build

**Stage 1: Builder (node:18-alpine)**
- Installs dependencies
- Builds React application
- Creates optimized production bundle

**Stage 2: Runtime (nginx:alpine)**
- Copies built files from Stage 1
- Configures nginx for SPA routing
- Injects environment variables
- Serves static content

### File Structure
```
/usr/share/nginx/html/
├── index.html          # React entry point
├── config.js           # Generated from env vars
├── static/             # JS, CSS bundles
│   ├── js/
│   └── css/
└── ...                 # Other static assets
```

### Health Check
The container includes a health check at `/health`:
```bash
curl http://localhost:3005/health
# Response: healthy
```

## Optimization Details

### Container Size Optimizations
1. **Multi-stage build**: Discards build tools (~500MB of node_modules)
2. **nginx:alpine**: Minimal base image (~5MB)
3. **npm ci**: Clean, reproducible dependency install
4. **Cache clearing**: Removes npm cache after install
5. **.dockerignore**: Excludes unnecessary files from build context

### Runtime Optimizations
1. **Gzip compression**: Enabled for all text assets
2. **Asset caching**: 1-year cache for static files
3. **No-cache headers**: For index.html and config.js
4. **SPA routing**: All routes serve index.html

### Security Features
1. **Non-root user**: nginx runs as nginx user
2. **Security headers**: X-Frame-Options, X-Content-Type-Options, X-XSS-Protection
3. **Health endpoint**: For container orchestration
4. **Minimal attack surface**: Only nginx and built assets

## Troubleshooting

### Container won't start
```bash
# Check logs
docker logs zokyo-app

# Check if port is already in use
lsof -i :3005

# Try different port
docker run -d -p 8080:80 --name zokyo-app zokyo-app
```

### App shows config errors
```bash
# Verify environment variables
docker exec zokyo-app cat /usr/share/nginx/html/config.js

# Restart with correct env vars
docker stop zokyo-app
docker rm zokyo-app
docker run -d -p 3005:80 -e MDAPI_URL="https://correct-url.com/api" --name zokyo-app zokyo-app
```

### Build fails
```bash
# Clean build with no cache
docker build --no-cache -t zokyo-app .

# Check disk space
docker system df

# Prune old images
docker system prune -a
```

### Performance issues
```bash
# Check container resources
docker stats zokyo-app

# View nginx logs
docker logs zokyo-app

# Access container shell
docker exec -it zokyo-app sh
```

### Kubernetes Issues

```bash
# Check pod status
kubectl describe pod <pod-name>

# View pod logs
kubectl logs -f <pod-name>

# Check events
kubectl get events --sort-by=.metadata.creationTimestamp

# Debug with temporary pod
kubectl run -it --rm debug --image=alpine --restart=Never -- sh
```

## Production Deployment

### Recommended Kubernetes Setup
1. Use Horizontal Pod Autoscaler (HPA)
2. Set proper resource requests/limits
3. Configure health checks (liveness/readiness probes)
4. Use Ingress with TLS/HTTPS
5. Store secrets in Kubernetes Secrets or external secret manager
6. Set up monitoring (Prometheus/Grafana)
7. Configure logging (ELK/Loki)
8. Use Pod Disruption Budgets for high availability

### Example HPA Configuration
```yaml
apiVersion: autoscaling/v2
kind: HorizontalPodAutoscaler
metadata:
  name: zokyo-hpa
spec:
  scaleTargetRef:
    apiVersion: apps/v1
    kind: Deployment
    name: zokyo-app
  minReplicas: 3
  maxReplicas: 10
  metrics:
  - type: Resource
    resource:
      name: cpu
      target:
        type: Utilization
        averageUtilization: 70
  - type: Resource
    resource:
      name: memory
      target:
        type: Utilization
        averageUtilization: 80
```

## Development

For development, you might want to:
1. Mount source code as volume
2. Use hot-reloading
3. Run Node dev server instead

```bash
# Development mode (not using Docker)
npm install
npm start
```

## License

See project LICENSE file.
