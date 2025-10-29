# Docker Setup for Zokyo Application

This project is fully dockerized with an optimized, minimal-size container configuration.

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

### 2. Run with Docker Compose (Recommended)

Create a `.env` file from the example:
```bash
cp .env.example .env
```

Edit `.env` with your configuration:
```env
MDAPI_URL=https://your-backend-api.com/api
API_KEY=your-openai-key
CLAUDE_API_KEY=your-anthropic-key
```

Start the container:
```bash
docker-compose up -d
```

The app will be available at `http://localhost:3005`

### 3. Run with Docker CLI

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

## Docker Compose

### Commands
```bash
# Start services
docker-compose up -d

# Stop services
docker-compose down

# View logs
docker-compose logs -f

# Rebuild and start
docker-compose up -d --build

# Scale (if needed)
docker-compose up -d --scale zokyo-app=3
```

### Configuration
Edit `docker-compose.yml` to customize:
- Port mappings
- Environment variables
- Resource limits
- Network configuration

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

## Production Deployment

### Recommended Setup
1. Use docker-compose or Kubernetes
2. Set proper environment variables
3. Use a reverse proxy (e.g., Traefik, nginx)
4. Enable HTTPS/TLS
5. Configure resource limits
6. Set up monitoring and logging

### Example with Resource Limits
```yaml
services:
  zokyo-app:
    image: zokyo-app:latest
    deploy:
      resources:
        limits:
          cpus: '0.5'
          memory: 128M
        reservations:
          cpus: '0.25'
          memory: 64M
```

### Docker Swarm / Kubernetes
The container is orchestration-ready with:
- Health checks
- Graceful shutdown handling
- Stateless design
- Environment-based configuration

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
