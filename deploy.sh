#!/bin/bash
set -e

# Function to log with timestamp
log() {
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] $1"
}

# Function to wait for condition
wait_for() {
    local description=$1
    local command=$2
    local max_attempts=${3:-60}
    local attempt=0
    
    log "Waiting for: $description"
    
    while ! eval "$command" > /dev/null 2>&1; do
        attempt=$((attempt + 1))
        if [ $attempt -ge $max_attempts ]; then
            log "ERROR: Timeout waiting for: $description"
            return 1
        fi
        sleep 2
    done
    
    log "✓ $description"
    return 0
}

# Main deployment function
main() {
    log "Starting deployment process..."
    
    # Ensure we're in the workspace
    cd /workspace
    
    # Install NGINX Ingress Controller
    log "=== Installing NGINX Ingress Controller ==="
    
    # Add helm repo
    helm repo add ingress-nginx https://kubernetes.github.io/ingress-nginx
    helm repo update
    
    # Install nginx-ingress
    helm install ingress-nginx ingress-nginx/ingress-nginx \
        --set controller.service.type=LoadBalancer \
        --set controller.ingressClassResource.default=true \
        --set controller.hostPort.enabled=false \
        --wait --timeout=5m
    
    log "NGINX Ingress Controller installed!"
    
    # Wait for ingress controller to be ready
    log "Waiting for ingress controller pods to be ready..."
    kubectl wait --namespace default \
        --for=condition=ready pod \
        --selector=app.kubernetes.io/component=controller \
        --timeout=180s
    
    log "Ingress controller is ready!"
    
    # Install wiki-chart
    log "=== Installing wiki-chart ==="
    
    helm install wiki-release /workspace/wiki-chart \
        --set fastapi.image_name=wiki-service:latest \
        --set fastapi.imagePullPolicy=Never \
        --wait --timeout=10m
    
    log "wiki-chart installed successfully!"
    
    # Wait for all pods to be ready
    log "=== Waiting for all pods to be ready ==="
    
    log "Waiting for PostgreSQL..."
    kubectl wait --for=condition=ready pod -l app=postgres --timeout=180s
    
    log "Waiting for FastAPI..."
    kubectl wait --for=condition=ready pod -l app=fastapi --timeout=180s
    
    log "Waiting for Prometheus..."
    kubectl wait --for=condition=ready pod -l app=prometheus --timeout=180s
    
    log "Waiting for Grafana..."
    kubectl wait --for=condition=ready pod -l app=grafana --timeout=180s
    
    log "=== All pods are ready! ==="
    
    # Show deployment status
    log "Deployment Status:"
    kubectl get pods
    echo ""
    kubectl get svc
    echo ""
    kubectl get ingress
    
    log "=== Deployment completed successfully! ==="
    
    # Test the endpoints
    log "=== Testing endpoints ==="
    
    # Wait a bit for services to fully initialize
    sleep 10
    
    # Test root endpoint
    log "Testing root endpoint..."
    if curl -s -f http://localhost:8080/ > /dev/null 2>&1; then
        log "✓ Root endpoint is responding"
    else
        log "⚠ Root endpoint not yet ready (may take a few more seconds)"
    fi
    
    log "=== Deployment script completed ==="
}

# Run main function
main
