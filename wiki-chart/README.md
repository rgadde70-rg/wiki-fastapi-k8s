# Wiki Chart - Helm Chart for Wikipedia-like Service

A Helm chart that deploys a complete Wikipedia-like service with FastAPI, PostgreSQL, Prometheus, and Grafana.

## Components

- **FastAPI**: Business logic layer for user and post management
- **PostgreSQL**: Persistent data storage
- **Prometheus**: Metrics collection
- **Grafana**: Metrics visualization

## Installation

```bash
# Install the chart
helm install wiki-release ./wiki-chart

# Install with custom values
helm install wiki-release ./wiki-chart --set fastapi.image_name=my-custom-image:tag

# Upgrade the release
helm upgrade wiki-release ./wiki-chart

# Uninstall the release
helm uninstall wiki-release
```

## Configuration

### FastAPI Configuration

| Parameter | Description | Default |
|-----------|-------------|---------|
| `fastapi.image_name` | Docker image name | `wiki-service:latest` |
| `fastapi.imagePullPolicy` | Image pull policy | `IfNotPresent` |
| `fastapi.replicaCount` | Number of replicas | `1` |
| `fastapi.port` | Service port | `8000` |
| `fastapi.resources.limits.cpu` | CPU limit | `500m` |
| `fastapi.resources.limits.memory` | Memory limit | `512Mi` |

### PostgreSQL Configuration

| Parameter | Description | Default |
|-----------|-------------|---------|
| `postgres.image` | Docker image | `postgres:16-alpine` |
| `postgres.port` | Service port | `5432` |
| `postgres.database` | Database name | `wikidb` |
| `postgres.username` | Database user | `postgres` |
| `postgres.password` | Database password | `postgres` |
| `postgres.storage` | Storage size | `1Gi` |
| `postgres.resources.limits.cpu` | CPU limit | `500m` |
| `postgres.resources.limits.memory` | Memory limit | `512Mi` |

### Prometheus Configuration

| Parameter | Description | Default |
|-----------|-------------|---------|
| `prometheus.image` | Docker image | `prom/prometheus:v2.48.0` |
| `prometheus.port` | Service port | `9090` |
| `prometheus.scrapeInterval` | Scrape interval | `15s` |
| `prometheus.storage` | Storage size | `2Gi` |

### Grafana Configuration

| Parameter | Description | Default |
|-----------|-------------|---------|
| `grafana.image` | Docker image | `grafana/grafana:10.2.2` |
| `grafana.port` | Service port | `3000` |
| `grafana.adminUser` | Admin username | `admin` |
| `grafana.adminPassword` | Admin password | `admin` |
| `grafana.storage` | Storage size | `1Gi` |

## Resource Requirements

- **Total CPU**: ~2 CPUs (across all components)
- **Total Memory**: ~4GB RAM
- **Total Storage**: ~5GB disk

## Endpoints

After installation, the following endpoints will be available:

- `/users/*` - User management API (FastAPI)
- `/posts/*` - Post management API (FastAPI)
- `/user/*` - Get user by ID (FastAPI)
- `/metrics` - Prometheus metrics (FastAPI)
- `/grafana/d/creation-dashboard-678/creation` - Grafana dashboard

## Testing

```bash
# Create a user
curl -X POST http://localhost/users -H "Content-Type: application/json" -d '{"name":"John Doe"}'

# Create a post
curl -X POST http://localhost/posts -H "Content-Type: application/json" -d '{"user_id":1,"content":"Hello World"}'

# Get user
curl http://localhost/user/1

# Get post
curl http://localhost/posts/1

# Check metrics
curl http://localhost/metrics
```
