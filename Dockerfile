# Part 2: Docker-in-Docker with k3d
# This Dockerfile creates a container that runs a complete k3d Kubernetes cluster
# with the wiki service, accessible on port 8080

# Use Docker-in-Docker image as base
FROM docker:27-dind

# Install required tools
RUN apk add --no-cache \
    bash \
    curl \
    wget \
    ca-certificates \
    openssl \
    git \
    jq \
    python3 \
    py3-pip

# Install kubectl
RUN curl -LO "https://dl.k8s.io/release/$(curl -L -s https://dl.k8s.io/release/stable.txt)/bin/linux/amd64/kubectl" && \
    chmod +x kubectl && \
    mv kubectl /usr/local/bin/

# Install helm
RUN curl https://raw.githubusercontent.com/helm/helm/main/scripts/get-helm-3 | bash

# Install k3d
RUN curl -s https://raw.githubusercontent.com/k3d-io/k3d/main/install.sh | bash

# Set working directory
WORKDIR /workspace

# Copy wiki-service (for building the image)
COPY wiki-service/ /workspace/wiki-service/

# Copy wiki-chart (for Helm deployment)
COPY wiki-chart/ /workspace/wiki-chart/

# Copy k3d configuration
COPY k3d-config.yaml /workspace/k3d-config.yaml

# Copy startup scripts (will create these next)
COPY entrypoint.sh /workspace/entrypoint.sh
COPY deploy.sh /workspace/deploy.sh

# Make scripts executable
RUN chmod +x /workspace/entrypoint.sh /workspace/deploy.sh

# Expose port 8080 for external access
EXPOSE 8080

# Set environment variables
ENV DOCKER_TLS_CERTDIR=/certs
ENV DOCKER_HOST=unix:///var/run/docker.sock

# Use entrypoint script to start everything
ENTRYPOINT ["/workspace/entrypoint.sh"]
