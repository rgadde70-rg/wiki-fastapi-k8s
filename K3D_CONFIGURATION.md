# k3d Cluster Configuration Guide

## Overview

The wiki cluster uses k3d (k3s in Docker) to run a lightweight Kubernetes cluster inside the container. This document explains the k3d configuration choices.

## Configuration File: k3d-config.yaml

### Cluster Topology

```yaml
servers: 1    # Single control plane node
agents: 0     # No worker nodes (single-node cluster)
```

**Rationale**:
- Single-node cluster reduces resource overhead
- Sufficient for development/demo purposes
- Keeps CPU/RAM within limits (2 CPU, 4GB RAM)

### Port Mapping

```yaml
ports:
  - port: 8080:80
    nodeFilters:
      - loadbalancer
```

**Port Flow**:
```
Host Machine:8080
    ↓
Container:8080
    ↓
k3d LoadBalancer:80
    ↓
NGINX Ingress Controller
    ↓
Kubernetes Services (FastAPI, Grafana, etc.)
```

### Disabled Components

```yaml
k3s:
  extraArgs:
    - arg: --disable=traefik      # Using NGINX Ingress instead
    - arg: --disable=metrics-server  # Save resources
```

**Why Disable**:
1. **Traefik**: We use NGINX Ingress Controller instead
   - More common in production
   - Assignment requirement
   - Better documentation

2. **Metrics-server**: Not needed for this demo
   - Prometheus handles metrics
   - Saves ~50MB RAM
   - Reduces CPU overhead

### Kubernetes Version

```yaml
image: rancher/k3s:v1.28.5-k3s1
```

**Version Choice**:
- k3s v1.28.5 (Kubernetes 1.28)
- Stable and well-tested
- Good compatibility with Helm charts
- Includes necessary APIs

### API Server Configuration

```yaml
kubeAPI:
  host: "0.0.0.0"
  hostIP: "0.0.0.0"
  hostPort: "6443"
```

**Why 0.0.0.0**:
- Binds to all interfaces
- Accessible from within container
- Required for Docker-in-Docker setup

## Resource Allocation

### k3d Overhead

The k3d cluster itself consumes minimal resources:
- **k3s server**: ~150MB RAM, ~100m CPU
- **k3d proxy/loadbalancer**: ~50MB RAM, ~50m CPU

**Total k3d overhead**: ~200MB RAM, ~150m CPU

### Remaining for Workloads

From the 2 CPU, 4GB RAM limit:
- **Available for workloads**: ~1.85 CPU, ~3.8GB RAM
- **Workload allocation** (from Part 1):
  - FastAPI: 500m CPU, 512Mi RAM
  - PostgreSQL: 500m CPU, 512Mi RAM
  - Prometheus: 500m CPU, 1Gi RAM
  - Grafana: 500m CPU, 512Mi RAM
  - NGINX Ingress: ~100m CPU, ~256Mi RAM
  - **Total**: ~2.1 CPU, ~2.8GB RAM

**Result**: Fits comfortably within limits with headroom for spikes.

## Network Configuration

### Service Networking

k3d uses Flannel for pod networking:
- **Pod CIDR**: 10.42.0.0/16 (default)
- **Service CIDR**: 10.43.0.0/16 (default)
- **DNS**: CoreDNS for service discovery

### LoadBalancer Type

k3d includes a built-in LoadBalancer:
- Implemented as a Docker container
- Routes traffic from host to services
- Supports port mapping
- No external cloud provider needed

### Ingress Flow

```
External Request → Container:8080
    ↓
k3d LoadBalancer:80
    ↓
NGINX Ingress Controller Service (LoadBalancer)
    ↓
Ingress Resource (routing rules)
    ↓
Backend Services (FastAPI, Grafana)
```

## Storage Configuration

### Default Storage Class

k3d includes `local-path` storage class:
- Uses host filesystem for persistence
- Automatic provisioning
- Suitable for single-node clusters

### PVC Behavior

All PVCs (PostgreSQL, Prometheus, Grafana) use local-path:
- Stored in k3d container filesystem
- Lost when container is deleted
- Sufficient for demo/testing

### Storage Locations

Inside k3d container:
- PostgreSQL data: `/var/lib/rancher/k3s/storage/pvc-xxx`
- Prometheus data: `/var/lib/rancher/k3s/storage/pvc-xxx`
- Grafana data: `/var/lib/rancher/k3s/storage/pvc-xxx`

## Cluster Lifecycle

### Creation

```bash
k3d cluster create --config /workspace/k3d-config.yaml
```

Time: ~30-45 seconds

### Verification

```bash
# Check cluster
k3d cluster list

# Check nodes
kubectl get nodes

# Check system pods
kubectl get pods -n kube-system
```

### Deletion

```bash
k3d cluster delete wiki-cluster
```

Automatic on container shutdown (handled by entrypoint.sh trap).

## Customization Options

### Increase Resources

To give k3s more resources, adjust container limits:
```bash
docker run --privileged -p 8080:8080 \
  --cpus=4 --memory=8g \
  wiki-cluster:latest
```

### Add Registry

Uncomment in k3d-config.yaml:
```yaml
registries:
  create:
    name: wiki-registry
    host: "0.0.0.0"
    hostPort: "5000"
```

### Persistent Storage

Uncomment in k3d-config.yaml:
```yaml
volumes:
  - volume: /tmp/k3d/wiki-data:/var/lib/rancher/k3s/storage
    nodeFilters:
      - server:*
```

Then mount host volume:
```bash
docker run --privileged -p 8080:8080 \
  -v /tmp/k3d-data:/tmp/k3d/wiki-data \
  wiki-cluster:latest
```

## Troubleshooting

### Cluster Won't Start

Check Docker daemon:
```bash
docker exec -it wiki-cluster docker info
```

Check k3d logs:
```bash
docker exec -it wiki-cluster k3d cluster list
```

### Port Already in Use

Change port mapping in k3d-config.yaml:
```yaml
ports:
  - port: 9090:80  # Use 9090 instead
```

### Out of Resources

Reduce workload replicas in values.yaml or increase Docker resources.

## Comparison: k3d vs k8s

| Feature | k3d | Standard k8s |
|---------|-----|--------------|
| Installation | Seconds | Minutes |
| Resource Usage | ~200MB | ~1-2GB |
| Complexity | Low | High |
| Production Ready | No | Yes |
| Good for | Dev/Test | Production |

## Security Considerations

### Current Setup (Demo)

- No TLS on API server
- No authentication beyond kubeconfig
- No network policies
- Privileged container required

### For Production

Would need:
- TLS certificates
- RBAC policies
- Network policies
- Non-privileged setup
- Secrets management
- Regular security updates

## Performance Tips

1. **Use SSD**: Faster disk = faster cluster
2. **Allocate RAM**: Give Docker more memory
3. **Disable unused features**: Already done (Traefik, metrics-server)
4. **Use local images**: We import wiki-service (no pull needed)
5. **Reduce log verbosity**: Set in k3s args if needed

## References

- [k3d Documentation](https://k3d.io)
- [k3s Documentation](https://k3s.io)
- [k3d Configuration Reference](https://k3d.io/v5.6.0/usage/configfile/)
