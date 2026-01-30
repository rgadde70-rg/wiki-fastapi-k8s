# Quick Start Guide - Part 2

## Build and Run

### Build the Container

```bash
# From the root directory
docker build -t wiki-cluster:latest .
```

Build time: ~5-10 minutes (depending on network speed)

### Run the Container

```bash
# Run the container
docker run --privileged -p 8080:8080 --name wiki-cluster wiki-cluster:latest

# Or run in detached mode
docker run -d --privileged -p 8080:8080 --name wiki-cluster wiki-cluster:latest
```

**Important**: The `--privileged` flag is required for Docker-in-Docker.

### Monitor the Startup

```bash
# View logs in real-time
docker logs -f wiki-cluster
```

Expected startup sequence:
1. Docker daemon starts (~10-15 seconds)
2. k3d cluster creates (~30-45 seconds)
3. wiki-service image builds (~30-60 seconds)
4. NGINX Ingress installs (~30-45 seconds)
5. Helm chart deploys (~60-90 seconds)
6. All pods become ready (~30-60 seconds)

**Total startup time: ~3-5 minutes**

## Test the Endpoints

### Root Endpoint
```bash
curl http://localhost:8080/
```

Expected response:
```json
{
  "message": "User and Post API",
  "endpoints": {
    "POST /users": "Create a new user",
    "POST /posts": "Create a new post",
    "GET /user/{id}": "Get user by ID",
    "GET /posts/{id}": "Get post by ID",
    "GET /metrics": "Prometheus metrics"
  }
}
```

### Create a User
```bash
curl -X POST http://localhost:8080/users \
  -H "Content-Type: application/json" \
  -d '{"name":"Alice"}'
```

Expected response:
```json
{
  "id": 1,
  "name": "Alice",
  "created_time": "2026-01-29T..."
}
```

### Create a Post
```bash
curl -X POST http://localhost:8080/posts \
  -H "Content-Type: application/json" \
  -d '{"user_id":1,"content":"My first post!"}'
```

Expected response:
```json
{
  "post_id": 1,
  "content": "My first post!",
  "user_id": 1,
  "created_time": "2026-01-29T..."
}
```

### Get User by ID
```bash
curl http://localhost:8080/user/1
```

### Get Post by ID
```bash
curl http://localhost:8080/posts/1
```

### Check Metrics
```bash
curl http://localhost:8080/metrics
```

Look for:
```
users_created_total 1.0
posts_created_total 1.0
```

### Access Grafana Dashboard

Open in browser:
```
http://localhost:8080/grafana/d/creation-dashboard-678/creation
```

Login credentials:
- Username: `admin`
- Password: `admin`

The dashboard shows:
- User creation rate (per second over 5 minutes)
- Post creation rate (per second over 5 minutes)
- Combined metrics with statistics

## Debugging

### Enter the Container
```bash
docker exec -it wiki-cluster sh
```

### Check k3d Cluster
```bash
docker exec -it wiki-cluster k3d cluster list
```

### Check Kubernetes Pods
```bash
docker exec -it wiki-cluster kubectl get pods
```

Expected output:
```
NAME                          READY   STATUS    RESTARTS   AGE
fastapi-xxxxx                 1/1     Running   0          2m
grafana-xxxxx                 1/1     Running   0          2m
ingress-nginx-xxxxx           1/1     Running   0          3m
postgres-xxxxx                1/1     Running   0          2m
prometheus-xxxxx              1/1     Running   0          2m
```

### Check Services
```bash
docker exec -it wiki-cluster kubectl get svc
```

### Check Ingress
```bash
docker exec -it wiki-cluster kubectl get ingress
```

### View Pod Logs
```bash
# FastAPI logs
docker exec -it wiki-cluster kubectl logs -l app=fastapi

# PostgreSQL logs
docker exec -it wiki-cluster kubectl logs -l app=postgres

# Prometheus logs
docker exec -it wiki-cluster kubectl logs -l app=prometheus

# Grafana logs
docker exec -it wiki-cluster kubectl logs -l app=grafana
```

## Stop and Clean Up

### Stop the Container
```bash
docker stop wiki-cluster
```

### Remove the Container
```bash
docker rm wiki-cluster
```

### Remove the Image
```bash
docker rmi wiki-cluster:latest
```

### Clean Everything
```bash
docker stop wiki-cluster
docker rm wiki-cluster
docker rmi wiki-cluster:latest
```

## Troubleshooting

### Problem: Container exits immediately
**Solution**: Check logs with `docker logs wiki-cluster`. Ensure `--privileged` flag is used.

### Problem: Ports already in use
**Solution**: Use a different port:
```bash
docker run --privileged -p 9090:8080 --name wiki-cluster wiki-cluster:latest
```
Then access via `http://localhost:9090/`

### Problem: Services not responding
**Solution**: Wait a few more minutes. Check progress with:
```bash
docker logs -f wiki-cluster
```

### Problem: "Connection refused" errors
**Solution**: 
1. Verify container is running: `docker ps`
2. Check if all pods are ready: `docker exec -it wiki-cluster kubectl get pods`
3. Wait for all pods to be in `Running` state

### Problem: Image build fails
**Solution**: Check Docker daemon is running inside container:
```bash
docker exec -it wiki-cluster docker info
```

## Performance Tips

### First Run
- Takes longer (~5 minutes) due to image building
- Subsequent runs are faster with cached images

### Resource Usage
- Monitor with: `docker stats wiki-cluster`
- Expected: ~2 CPUs, ~2.5GB RAM

### Reduce Startup Time
- Pre-build wiki-service image and load it
- Use image registry for faster pulls

## Success Indicators

✅ Container starts and stays running
✅ Docker logs show "Wiki Cluster is ready!"
✅ All endpoints respond correctly
✅ Grafana dashboard is accessible
✅ Metrics are being collected
✅ Can create users and posts successfully

## File Structure for Part 2

```
/
├── Dockerfile              # Root container definition
├── entrypoint.sh          # Container startup script
├── deploy.sh              # Kubernetes deployment script
├── .dockerignore          # Build optimization
├── README-PART2.md        # Detailed documentation
├── QUICKSTART.md          # This file
├── wiki-service/          # FastAPI service
└── wiki-chart/            # Helm chart
```
