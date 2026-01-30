# Wiki Service - FastAPI Docker Image

This directory contains the Dockerfile and necessary files to build the FastAPI Wikipedia-like service.

## Building the Docker Image

```bash
docker build -t wiki-service:latest .
```

## Running the Container

```bash
docker run -d -p 8000:8000 \
  -e DB_HOST=postgres \
  -e DB_PORT=5432 \
  -e DB_USER=postgres \
  -e DB_PASSWORD=postgres \
  -e DB_NAME=wikidb \
  --name wiki-service \
  wiki-service:latest
```

## Environment Variables

- `DB_HOST`: PostgreSQL host (default: localhost)
- `DB_PORT`: PostgreSQL port (default: 5432)
- `DB_USER`: PostgreSQL user (default: postgres)
- `DB_PASSWORD`: PostgreSQL password (default: postgres)
- `DB_NAME`: Database name (default: wikidb)

## Endpoints

- `POST /users` - Create a new user
- `POST /posts` - Create a new post
- `GET /user/{id}` - Get user by ID
- `GET /posts/{id}` - Get post by ID
- `GET /metrics` - Prometheus metrics endpoint
