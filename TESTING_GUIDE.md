# Step 8: Testing & Validation Guide

## Pre-requisites

1. ✅ All files verified and present
2. ⚠️ Docker Desktop must be running
3. ⚠️ Port 8080 should be available

## Testing Phases

### Phase 1: Pre-Build Verification ✅ COMPLETE

Run the verification script:
```powershell
.\test-part2.ps1
```

**What it checks:**
- All required files present
- Docker daemon running
- Port 8080 availability
- No conflicting containers

**Status:** Files verified ✅

---

### Phase 2: Build the Docker Image

**Command:**
```bash
docker build -t wiki-cluster:latest .
```

**Expected output:**
```
[+] Building X.Xs (N/N) FINISHED
 => [internal] load build definition from Dockerfile
 => [internal] load .dockerignore
 => [internal] load metadata for docker.io/library/docker:27-dind
 => [1/8] FROM docker.io/library/docker:27-dind
 => [2/8] RUN apk add --no-cache bash curl wget...
 => [3/8] RUN curl -LO "https://dl.k8s.io/release...
 => [4/8] RUN curl https://raw.githubusercontent.com/helm...
 => [5/8] RUN curl -s https://raw.githubusercontent.com/k3d-io...
 => [6/8] COPY wiki-service/ /workspace/wiki-service/
 => [7/8] COPY wiki-chart/ /workspace/wiki-chart/
 => [8/8] COPY k3d-config.yaml entrypoint.sh deploy.sh...
 => exporting to image
 => => naming to docker.io/library/wiki-cluster:latest
```

**Expected time:** 3-5 minutes (first build)

**Verification:**
```bash
# Check image was created
docker images wiki-cluster:latest

# Check image size (should be ~500MB-1GB)
docker images wiki-cluster:latest --format "{{.Size}}"
```

**Troubleshooting:**
- If build fails at apk packages: Network issue, retry
- If build fails at kubectl/helm: Check internet connection
- If build fails at COPY: Check files exist in current directory

---

### Phase 3: Run the Container

**Command (Interactive):**
```bash
docker run --privileged -p 8080:8080 --name wiki-cluster wiki-cluster:latest
```

**Command (Detached):**
```bash
docker run -d --privileged -p 8080:8080 --name wiki-cluster wiki-cluster:latest
```

**Expected startup sequence:**
```
==========================================
Starting Wiki Cluster Container
==========================================
[2026-01-29 ...] === Step 1: Starting Docker daemon ===
[2026-01-29 ...] Starting Docker daemon...
[2026-01-29 ...] Waiting for Docker daemon to be ready...
[2026-01-29 ...] Docker daemon is ready!
[2026-01-29 ...] === Step 2: Creating k3d cluster ===
[2026-01-29 ...] Creating k3d cluster...
[2026-01-29 ...] k3d cluster created successfully!
[2026-01-29 ...] === Step 3: Building and importing wiki-service image ===
[2026-01-29 ...] Building wiki-service Docker image...
[2026-01-29 ...] wiki-service image built successfully!
[2026-01-29 ...] Importing wiki-service image into k3d cluster...
[2026-01-29 ...] Image imported successfully!
[2026-01-29 ...] === Step 4: Deploying services ===
[2026-01-29 ...] Starting deployment process...
[2026-01-29 ...] === Installing NGINX Ingress Controller ===
[2026-01-29 ...] NGINX Ingress Controller installed!
[2026-01-29 ...] === Installing wiki-chart ===
[2026-01-29 ...] wiki-chart installed successfully!
[2026-01-29 ...] === Waiting for all pods to be ready ===
[2026-01-29 ...] Waiting for PostgreSQL...
[2026-01-29 ...] Waiting for FastAPI...
[2026-01-29 ...] Waiting for Prometheus...
[2026-01-29 ...] Waiting for Grafana...
[2026-01-29 ...] === All pods are ready! ===
[2026-01-29 ...] ==========================================
[2026-01-29 ...] Wiki Cluster is ready!
[2026-01-29 ...] ==========================================
```

**Expected time:** 3-5 minutes

**Monitor in another terminal:**
```bash
# View logs
docker logs -f wiki-cluster

# Check resource usage
docker stats wiki-cluster
```

---

### Phase 4: Verify Container is Running

**Check container status:**
```bash
docker ps --filter "name=wiki-cluster"
```

Expected output:
```
CONTAINER ID   IMAGE                    STATUS         PORTS                    NAMES
xxxxxxxxxxxxx  wiki-cluster:latest      Up X minutes   0.0.0.0:8080->8080/tcp   wiki-cluster
```

**Check inside the container:**
```bash
# Enter container
docker exec -it wiki-cluster sh

# Inside container, check k3d
k3d cluster list

# Check nodes
kubectl get nodes

# Check pods
kubectl get pods

# Check services
kubectl get svc

# Check ingress
kubectl get ingress

# Exit
exit
```

---

### Phase 5: Test Endpoints

#### Test 1: Root Endpoint
```bash
curl http://localhost:8080/
```

**Expected response:**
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

#### Test 2: Create User
```bash
curl -X POST http://localhost:8080/users \
  -H "Content-Type: application/json" \
  -d '{"name":"Alice"}'
```

**Expected response:**
```json
{
  "id": 1,
  "name": "Alice",
  "created_time": "2026-01-29T..."
}
```

#### Test 3: Get User
```bash
curl http://localhost:8080/user/1
```

**Expected response:**
```json
{
  "id": 1,
  "name": "Alice",
  "created_time": "2026-01-29T..."
}
```

#### Test 4: Create Post
```bash
curl -X POST http://localhost:8080/posts \
  -H "Content-Type: application/json" \
  -d '{"user_id":1,"content":"Hello from Docker-in-Docker!"}'
```

**Expected response:**
```json
{
  "post_id": 1,
  "content": "Hello from Docker-in-Docker!",
  "user_id": 1,
  "created_time": "2026-01-29T..."
}
```

#### Test 5: Get Post
```bash
curl http://localhost:8080/posts/1
```

#### Test 6: Check Metrics
```bash
curl http://localhost:8080/metrics | grep -E "users_created_total|posts_created_total"
```

**Expected output:**
```
users_created_total 1.0
posts_created_total 1.0
```

#### Test 7: Grafana Dashboard

**Open in browser:**
```
http://localhost:8080/grafana/d/creation-dashboard-678/creation
```

**Login:**
- Username: `admin`
- Password: `admin`

**Expected:**
- Dashboard loads successfully
- Shows "User Creation Rate" panel
- Shows "Post Creation Rate" panel
- Shows "Combined Creation Rate" panel
- Graphs display data after creating users/posts

---

### Phase 6: Stress Test (Optional)

#### Create Multiple Users
```bash
for i in {1..10}; do
  curl -X POST http://localhost:8080/users \
    -H "Content-Type: application/json" \
    -d "{\"name\":\"User$i\"}"
  sleep 1
done
```

#### Create Multiple Posts
```bash
for i in {1..20}; do
  curl -X POST http://localhost:8080/posts \
    -H "Content-Type: application/json" \
    -d "{\"user_id\":1,\"content\":\"Post $i\"}"
  sleep 0.5
done
```

#### Verify Metrics
```bash
curl http://localhost:8080/metrics | grep -E "users_created_total|posts_created_total"
```

Should show:
```
users_created_total 11.0
posts_created_total 21.0
```

---

### Phase 7: Resource Monitoring

**Monitor container resources:**
```bash
docker stats wiki-cluster
```

**Expected values:**
- CPU: Should stabilize around 1.5-2 cores
- Memory: Should be around 2-3GB
- Should stay within limits

**Inside container:**
```bash
docker exec -it wiki-cluster kubectl top nodes
docker exec -it wiki-cluster kubectl top pods
```

---

### Phase 8: Cleanup

**Stop container:**
```bash
docker stop wiki-cluster
```

**Remove container:**
```bash
docker rm wiki-cluster
```

**Remove image:**
```bash
docker rmi wiki-cluster:latest
```

**Full cleanup:**
```bash
docker stop wiki-cluster 2>/dev/null
docker rm wiki-cluster 2>/dev/null
docker rmi wiki-cluster:latest 2>/dev/null
```

---

## Success Criteria Checklist

### Build Phase
- [ ] Docker image builds without errors
- [ ] Image size is reasonable (~500MB-1GB)
- [ ] All layers complete successfully

### Startup Phase
- [ ] Container starts with --privileged flag
- [ ] Docker daemon starts inside container
- [ ] k3d cluster creates successfully
- [ ] wiki-service image builds inside container
- [ ] Image imports to k3d
- [ ] NGINX Ingress installs
- [ ] wiki-chart deploys
- [ ] All pods reach Running state
- [ ] Startup completes in 3-5 minutes

### Functionality Phase
- [ ] Root endpoint responds
- [ ] Can create users
- [ ] Can get users by ID
- [ ] Can create posts
- [ ] Can get posts by ID
- [ ] Metrics endpoint works
- [ ] Grafana dashboard accessible
- [ ] Dashboard shows metrics
- [ ] All API endpoints work

### Resource Phase
- [ ] CPU usage within limits (~2 cores)
- [ ] Memory usage within limits (~3-4GB)
- [ ] Disk usage within limits (~5GB)
- [ ] Container remains stable

---

## Common Issues & Solutions

### Issue: Docker not running
**Solution:** Start Docker Desktop

### Issue: Port 8080 in use
**Solution:** Use different port: `-p 9090:8080`

### Issue: Container exits immediately
**Solution:** Check logs: `docker logs wiki-cluster`

### Issue: Permission denied
**Solution:** Ensure `--privileged` flag is used

### Issue: Timeout during startup
**Solution:** Wait longer, check logs for errors

### Issue: Services not accessible
**Solution:** 
1. Check all pods running: `docker exec -it wiki-cluster kubectl get pods`
2. Check ingress: `docker exec -it wiki-cluster kubectl get ingress`
3. Wait a bit longer for initialization

### Issue: 404 on endpoints
**Solution:** Verify ingress rules are correct

---

## Next Steps After Testing

If all tests pass:
1. ✅ Part 2 is complete!
2. ✅ Create final deliverable ZIP
3. ✅ Test ZIP extraction and build
4. ✅ Prepare submission

---

## Test Results Template

```
=== Part 2 Test Results ===
Date: _______________
Docker Version: _______________

[ ] Phase 1: Pre-build verification - PASS/FAIL
[ ] Phase 2: Docker build - PASS/FAIL (Time: _______)
[ ] Phase 3: Container startup - PASS/FAIL (Time: _______)
[ ] Phase 4: Container verification - PASS/FAIL
[ ] Phase 5: Endpoint tests - PASS/FAIL
    [ ] Root endpoint
    [ ] Create user
    [ ] Get user
    [ ] Create post
    [ ] Get post
    [ ] Metrics
    [ ] Grafana dashboard
[ ] Phase 6: Stress test - PASS/FAIL
[ ] Phase 7: Resource monitoring - PASS/FAIL
    CPU: _____
    Memory: _____
    Disk: _____

Overall: PASS/FAIL
Notes: _______________
```
