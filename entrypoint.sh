#!/bin/bash
set -e

echo "=========================================="
echo "Starting Wiki Cluster Container"
echo "=========================================="

# Function to log with timestamp
log() {
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] $1"
}

# Function to wait for Docker daemon
wait_for_docker() {
    log "Starting Docker daemon..."
    
    # Start Docker daemon in background
    dockerd-entrypoint.sh &
    
    log "Waiting for Docker daemon to be ready..."
    local max_attempts=30
    local attempt=0
    
    while ! docker info > /dev/null 2>&1; do
        attempt=$((attempt + 1))
        if [ $attempt -ge $max_attempts ]; then
            log "ERROR: Docker daemon failed to start after $max_attempts attempts"
            exit 1
        fi
        log "Attempt $attempt/$max_attempts - Docker not ready yet..."
        sleep 2
    done
    
    log "Docker daemon is ready!"
    docker version
}

# Function to create k3d cluster
create_k3d_cluster() {
    log "Creating k3d cluster..."
    
    # Create k3d cluster with configuration
    # Using config file if available, otherwise use command-line flags
    if [ -f /workspace/k3d-config.yaml ]; then
        log "Using k3d configuration file..."
        k3d cluster create --config /workspace/k3d-config.yaml
    else
        log "Using command-line configuration..."
        # Create k3d cluster with port mapping
        # Map port 8080 (container) to port 80 (k3d loadbalancer)
        k3d cluster create wiki-cluster \
            --api-port 6443 \
            --port "8080:80@loadbalancer" \
            --servers 1 \
            --agents 0 \
            --k3s-arg "--disable=traefik@server:0" \
            --k3s-arg "--disable=metrics-server@server:0" \
            --wait
    fi
    
    log "k3d cluster created successfully!"
    
    # Set kubeconfig
    export KUBECONFIG="$(k3d kubeconfig write wiki-cluster)"
    log "KUBECONFIG set to: $KUBECONFIG"
    
    # Wait for cluster to be ready
    log "Waiting for cluster to be ready..."
    kubectl wait --for=condition=Ready nodes --all --timeout=120s
    
    log "Cluster is ready!"
    kubectl get nodes
}

# Function to build and import wiki-service image
build_and_import_image() {
    log "Building wiki-service Docker image..."
    
    cd /workspace/wiki-service
    docker build -t wiki-service:latest .
    
    log "wiki-service image built successfully!"
    
    log "Importing wiki-service image into k3d cluster..."
    k3d image import wiki-service:latest -c wiki-cluster
    
    log "Image imported successfully!"
    cd /workspace
}

# Main execution
main() {
    log "=== Step 1: Starting Docker daemon ==="
    wait_for_docker
    
    log "=== Step 2: Creating k3d cluster ==="
    create_k3d_cluster
    
    log "=== Step 3: Building and importing wiki-service image ==="
    build_and_import_image
    
    log "=== Step 4: Deploying services ==="
    /workspace/deploy.sh
    
    log "=========================================="
    log "Wiki Cluster is ready!"
    log "=========================================="
    log "Access the services at:"
    log "  - API Root:        http://localhost:8080/"
    log "  - Create User:     http://localhost:8080/users"
    log "  - Create Post:     http://localhost:8080/posts"
    log "  - Metrics:         http://localhost:8080/metrics"
    log "  - Grafana:         http://localhost:8080/grafana/d/creation-dashboard-678/creation"
    log "                     (Login: admin/admin)"
    log "=========================================="
    
    # Keep container running and show logs
    log "Monitoring cluster... (Press Ctrl+C to stop)"
    
    # Tail logs from all pods
    kubectl get pods -A
    
    # Keep container alive
    tail -f /dev/null
}

# Handle shutdown gracefully
trap 'log "Shutting down..."; k3d cluster delete wiki-cluster; exit 0' SIGTERM SIGINT

# Run main function
main
