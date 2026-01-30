# Part 1 Installation and Testing Guide

This guide covers the installation and testing of the Wikipedia-like service Helm chart for Part 1 of the assignment.

## Prerequisites

- Kubernetes cluster (e.g., k3d, minikube, or any K8s cluster)
- Helm 3.x installed
- kubectl configured to access the cluster
- Docker with the `wiki-service:latest` image built

## Resource Requirements

The chart deploys the following resources within the specified limits:

### CPU Allocation
- FastAPI: 500m (limit), 250m (request)
- PostgreSQL: 500m (limit), 250m (request)
- Prometheus: 500m (limit), 250m (request)
- Grafana: 500m (limit), 250m (request)
- **Total: 2 CPUs (limit), 1 CPU (request)**

### Memory Allocation
- FastAPI: 512Mi (limit), 256Mi (request)
- PostgreSQL: 512Mi (limit), 256Mi (request)
- Prometheus: 1Gi (limit), 512Mi (request)
- Grafana: 512Mi (limit), 256Mi (request)
- **Total: ~2.5GB RAM (limit), ~1.5GB RAM (request)**

### Storage Allocation
- PostgreSQL PVC: 1Gi
- Prometheus PVC: 2Gi
- Grafana PVC: 1Gi
- **Total: 4GB disk**

## Kubernetes Resources Created

The Helm chart creates:
- **1 Secret**: PostgreSQL credentials
- **5 ConfigMaps**: Postgres config, Prometheus config, Grafana datasource, dashboard provider, dashboard
- **3 PVCs**: PostgreSQL, Prometheus, Grafana storage
- **4 Services**: FastAPI, PostgreSQL, Prometheus, Grafana
- **4 Deployments**: FastAPI, PostgreSQL, Prometheus, Grafana
- **1 Ingress**: Routes for all services

## Installation Steps

### 1. Build the FastAPI Docker Image

```bash
cd wiki-service
docker build -t wiki-service:latest .
cd ..
```

### 2. (Optional) If using k3d, import the image

```bash
# Create a k3d cluster if you don't have one
k3d cluster create wiki-cluster --servers 1 --agents 1 --port "8080:80@loadbalancer"

# Import the image
k3d image import wiki-service:latest -c wiki-cluster
```

### 3. Install NGINX Ingress Controller

```bash
# For k3d (Traefik is included, but we need nginx)
helm repo add ingress-nginx https://kubernetes.github.io/ingress-nginx
helm repo update
helm install ingress-nginx ingress-nginx/ingress-nginx \
  --set controller.service.type=LoadBalancer

# Wait for ingress controller to be ready
kubectl wait --namespace default \
  --for=condition=ready pod \
  --selector=app.kubernetes.io/component=controller \
  --timeout=120s
```

### 4. Validate the Helm Chart

```bash
# Lint the chart
helm lint ./wiki-chart

# Dry run to see what will be created
helm install wiki-release ./wiki-chart --dry-run --debug
```

### 5. Install the Chart

```bash
# Install with default values
helm install wiki-release ./wiki-chart

# OR install with custom image name
helm install wiki-release ./wiki-chart --set fastapi.image_name=my-image:tag
```

### 6. Monitor the Installation

```bash
# Watch all pods come up
kubectl get pods -w

# Check all resources
kubectl get all

# Check PVCs
kubectl get pvc
```

Wait until all pods are in `Running` state (this may take 2-3 minutes).

## Verification Steps

### 1. Check Pod Status

```bash
kubectl get pods
```

Expected output (all Running):
```
NAME                          READY   STATUS    RESTARTS   AGE
fastapi-xxxxx                 1/1     Running   0          2m
postgres-xxxxx                1/1     Running   0          2m
prometheus-xxxxx              1/1     Running   0          2m
grafana-xxxxx                 1/1     Running   0          2m
```

### 2. Check Services

```bash
kubectl get svc
```

### 3. Check Ingress

```bash
kubectl get ingress
```

### 4. Get Ingress IP/Host

```bash
# Get the ingress IP
kubectl get ingress wiki-ingress -o jsonpath='{.status.loadBalancer.ingress[0].ip}'

# OR for hostname
kubectl get ingress wiki-ingress -o jsonpath='{.status.loadBalancer.ingress[0].hostname}'
```

## Testing the Endpoints

### Method 1: Using localhost (if ingress is on localhost)

```bash
# Test root endpoint
curl http://localhost/

# Create a user
curl -X POST http://localhost/users \
  -H "Content-Type: application/json" \
  -d '{"name":"John Doe"}'

# Expected response:
# {"id":1,"name":"John Doe","created_time":"2026-01-29T..."}

# Create another user
curl -X POST http://localhost/users \
  -H "Content-Type: application/json" \
  -d '{"name":"Jane Smith"}'

# Get user by ID
curl http://localhost/user/1

# Create a post
curl -X POST http://localhost/posts \
  -H "Content-Type: application/json" \
  -d '{"user_id":1,"content":"Hello World!"}'

# Expected response:
# {"post_id":1,"content":"Hello World!","user_id":1,"created_time":"2026-01-29T..."}

# Get post by ID
curl http://localhost/posts/1

# Check Prometheus metrics
curl http://localhost/metrics

# You should see:
# users_created_total 2.0
# posts_created_total 1.0
```

### Method 2: Using port-forward (if ingress not accessible)

```bash
# Port-forward FastAPI service
kubectl port-forward svc/fastapi-service 8000:8000

# In another terminal, test endpoints
curl http://localhost:8000/
curl -X POST http://localhost:8000/users -H "Content-Type: application/json" -d '{"name":"Test User"}'
```

## Accessing Grafana Dashboard

### Option 1: Through Ingress

```bash
# Open in browser
http://localhost/grafana/d/creation-dashboard-678/creation

# Login credentials:
# Username: admin
# Password: admin
```

### Option 2: Through Port-Forward

```bash
# Port-forward Grafana service
kubectl port-forward svc/grafana-service 3000:3000

# Open in browser
http://localhost:3000/d/creation-dashboard-678/creation

# Login credentials:
# Username: admin
# Password: admin
```

### What to Expect in Dashboard

The dashboard shows 3 panels:
1. **User Creation Rate**: Rate of users created per second over 5-minute window
2. **Post Creation Rate**: Rate of posts created per second over 5-minute window
3. **Combined Creation Rate**: Both metrics together with statistics

## Troubleshooting

### Pods Not Starting

```bash
# Check pod logs
kubectl logs <pod-name>

# Describe pod for events
kubectl describe pod <pod-name>
```

### Database Connection Issues

```bash
# Check PostgreSQL logs
kubectl logs -l app=postgres

# Check FastAPI logs
kubectl logs -l app=fastapi
```

### Ingress Not Working

```bash
# Check ingress details
kubectl describe ingress wiki-ingress

# Check ingress controller logs
kubectl logs -l app.kubernetes.io/component=controller -n ingress-nginx
```

### Metrics Not Appearing in Grafana

```bash
# Check Prometheus is scraping FastAPI
kubectl port-forward svc/prometheus-service 9090:9090
# Open http://localhost:9090 and check targets

# Check Grafana logs
kubectl logs -l app=grafana
```

## Updating the Chart

```bash
# Update values
helm upgrade wiki-release ./wiki-chart --set fastapi.replicaCount=2

# Update with new values file
helm upgrade wiki-release ./wiki-chart -f custom-values.yaml
```

## Uninstalling

```bash
# Uninstall the release
helm uninstall wiki-release

# Delete PVCs if needed
kubectl delete pvc --all
```

## Configuration Options

All configuration is in `values.yaml`. Key options:

```yaml
# Change FastAPI image
fastapi.image_name: "your-registry/wiki-service:v1.0"

# Change database credentials
postgres.username: "myuser"
postgres.password: "mypassword"
postgres.database: "mydb"

# Adjust resources
fastapi.resources.limits.cpu: "1000m"
fastapi.resources.limits.memory: "1Gi"

# Change Grafana admin password
grafana.adminPassword: "secure-password"
```

## Success Criteria

✅ All pods are Running
✅ All PVCs are Bound
✅ Ingress has an IP/hostname assigned
✅ FastAPI endpoints respond correctly
✅ Users and posts can be created
✅ Metrics endpoint returns data
✅ Grafana dashboard is accessible at `/grafana/d/creation-dashboard-678/creation`
✅ Dashboard shows creation rate metrics
✅ Total resources: ≤ 2 CPUs, ≤ 4GB RAM, ≤ 5GB disk
