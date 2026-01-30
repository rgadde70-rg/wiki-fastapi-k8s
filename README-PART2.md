# Part 2: Docker-in-Docker with k3d

This directory contains the implementation for Part 2 of the assignment, which runs the entire Kubernetes cluster inside a Docker container.

## Overview

Part 2 wraps the entire wiki-service deployment (from Part 1) into a single Docker container using:
- **Docker-in-Docker (DinD)**: Runs Docker daemon inside the container
- **k3d**: Lightweight Kubernetes distribution that runs in Docker
- **All Part 1 components**: FastAPI, PostgreSQL, Prometheus, Grafana

## Architecture

```
Docker Container (--privileged)
├── Docker Daemon (DinD)
│   └── k3d Cluster
│       ├── wiki-service (FastAPI)
│       ├── PostgreSQL
│       ├── Prometheus
│       ├── Grafana
│       └── NGINX Ingress Controller
└── Port 8080 → k3d LoadBalancer → Services
```

## Directory Structure

```
/
├── Dockerfile              # Root Dockerfile (builds the container)
├── entrypoint.sh          # Starts Docker daemon and k3d cluster
├── deploy.sh              # Deploys the Helm chart
├── wiki-service/          # FastAPI service (from Part 1)
└── wiki-chart/            # Helm chart (from Part 1)
```

## How It Works

1. **Container Starts**: `docker run --privileged -p 8080:8080`
2. **entrypoint.sh runs**:
   - Starts Docker daemon in background
   - Waits for Docker to be ready
   - Creates k3d cluster with port 8080 mapped
   - Imports wiki-service image into k3d
3. **deploy.sh runs**:
   - Builds wiki-service Docker image
   - Installs NGINX Ingress Controller
   - Deploys Helm chart
   - Waits for all pods to be ready
4. **Services Available**: All endpoints accessible on port 8080

## Building the Container

```bash
# Build the container image
docker build -t wiki-cluster:latest .
```

This will:
- Use Docker-in-Docker base image
- Install kubectl, helm, and k3d
- Copy wiki-service and wiki-chart
- Set up entrypoint scripts

## Running the Container

```bash
# Run the container (requires --privileged for DinD)
docker run --privileged -p 8080:8080 --name wiki-cluster wiki-cluster:latest

# Run in detached mode
docker run -d --privileged -p 8080:8080 --name wiki-cluster wiki-cluster:latest

# View logs
docker logs -f wiki-cluster
```

**Note**: The `--privileged` flag is required for Docker-in-Docker to work.

## Accessing the Services

Once the container is running and all services are ready:

```bash
# Root endpoint
curl http://localhost:8080/

# Create a user
curl -X POST http://localhost:8080/users \
  -H "Content-Type: application/json" \
  -d '{"name":"John Doe"}'

# Create a post
curl -X POST http://localhost:8080/posts \
  -H "Content-Type: application/json" \
  -d '{"user_id":1,"content":"Hello World"}'

# Get user
curl http://localhost:8080/user/1

# Get post
curl http://localhost:8080/posts/1

# Check metrics
curl http://localhost:8080/metrics

# Access Grafana dashboard (in browser)
http://localhost:8080/grafana/d/creation-dashboard-678/creation
# Login: admin / admin
```

## Startup Time

The container takes approximately 2-3 minutes to fully start:
- Docker daemon: ~10-15 seconds
- k3d cluster creation: ~30-45 seconds
- Image building: ~30-60 seconds
- Helm deployment: ~60-90 seconds
- Pod readiness: ~30-60 seconds

Watch the logs to see progress:
```bash
docker logs -f wiki-cluster
```

## Troubleshooting

### Container won't start
```bash
# Check if --privileged flag is used
docker run --privileged -p 8080:8080 wiki-cluster:latest

# Check logs
docker logs wiki-cluster
```

### Services not accessible
```bash
# Enter the container
docker exec -it wiki-cluster sh

# Check k3d cluster
k3d cluster list

# Check pods
kubectl get pods

# Check services
kubectl get svc

# Check ingress
kubectl get ingress
```

### Port 8080 already in use
```bash
# Use a different port
docker run --privileged -p 9090:8080 wiki-cluster:latest

# Then access via http://localhost:9090/
```

## Stopping and Cleaning Up

```bash
# Stop the container
docker stop wiki-cluster

# Remove the container
docker rm wiki-cluster

# Remove the image
docker rmi wiki-cluster:latest
```

## Technical Details

### Port Mapping Flow
```
Host:8080 → Container:8080 → k3d LoadBalancer:80 → Ingress → Services
```

### k3d Cluster Configuration
- Name: `wiki-cluster`
- Servers: 1
- Agents: 0 (single-node for resource efficiency)
- Port mapping: `8080:80@loadbalancer`
- Traefik: Disabled (using NGINX Ingress instead)

### Resource Constraints
Same as Part 1:
- CPU: 2 cores
- RAM: ~2.5GB
- Disk: ~4.85GB

### Docker-in-Docker
- Uses `docker:27-dind` base image
- Docker daemon runs with default settings
- No TLS (simplified for local use)

## Files Created for Part 2

- `Dockerfile` - Main container definition
- `entrypoint.sh` - Container startup script
- `deploy.sh` - Kubernetes deployment script
- `.dockerignore` - Excludes unnecessary files from build

## Differences from Part 1

Part 1:
- Deploy to existing Kubernetes cluster
- Requires external k8s, helm, kubectl

Part 2:
- Complete self-contained solution
- Everything runs in one container
- Only requires Docker on host
- Exposes port 8080

## Success Criteria

✅ Container builds successfully
✅ Container starts without errors
✅ k3d cluster creates successfully
✅ All pods reach Running state
✅ All endpoints accessible on port 8080
✅ Grafana dashboard accessible
✅ Metrics collection working
✅ Database persistence working

## Notes

- First startup is slower (image building)
- Subsequent restarts are faster (images cached)
- Data is ephemeral (lost when container stops)
- For production, consider persistent volumes
