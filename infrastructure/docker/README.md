# Docker Configuration

This directory contains Docker build definitions, Docker Compose
configurations, and Nginx reverse proxy settings for local development and
testing of ExpoScholar. These configurations enable rapid development cycles,
consistent environments, and easy integration testing.

## Overview

The Docker setup provides a complete, self-contained development environment
that mirrors production architecture:

- **Multi-container stack**: Orchestrates all ExpoScholar components (Django
  server, Flutter web app, PostgreSQL, Redis, Nginx) in a single command.

- **Development-friendly**: Hot-reload support, volume mounts for live code
  editing, and comprehensive logging.

- **Production-like**: Uses production-grade configurations (Gunicorn, Nginx
  reverse proxy) to catch issues early.

- **Security features**: Includes bot blocker, honeypot, and maintenance mode
  configurations for testing security features.

## File Inventory

- `Dockerfile`: Multi-stage build for Django server with Python 3.11, Gunicorn,
  and production dependencies. Optimized for layer caching and minimal image
  size.

- `Dockerfile.mobile`: Flutter web build container based on Ubuntu 20.04.
  Compiles Flutter web application and serves static assets via Nginx.

- `docker-compose.yml`: Complete Docker Compose stack defining all services,
  networks, volumes, and dependencies. Includes development and production
  configurations.

- `nginx.conf`: Production-grade Nginx reverse proxy configuration with bot
  blocker integration, honeypot endpoints, maintenance mode support, and
  optimized settings for large file uploads.

- `.dockerignore`: Patterns for excluding files from Docker build context,
  reducing build time and image size.

## Prerequisites

- **Docker**: Version 20.10+ installed and running
- **Docker Compose**: Version 2.0+ (or use `docker compose` command)
- **Make**: For using Makefile targets (optional but recommended)
- **Disk space**: At least 10GB free for images and volumes
- **Memory**: Minimum 4GB RAM recommended for full stack

## Quick Start

### Using Makefile (Recommended)

From the repository root:

```bash
# Build all Docker images
make docker-build

# Start full development stack
make docker-test

# View logs from all services
make docker-test-logs

# Stop services
make docker-test-stop

# Clean up images and volumes
make docker-clean
```

### Using Docker Compose Directly

```bash
# Navigate to docker directory
cd infrastructure/docker

# Build and start all services
docker-compose up -d

# View logs
docker-compose logs -f

# Stop services
docker-compose down

# Stop and remove volumes
docker-compose down -v
```

## Service Architecture

### Service Overview

| Service | Port | Purpose | Image |
|---------|------|---------|-------|
| `server` | 8000 | Django application server (Gunicorn) | `exposcholar-server:latest` |
| `mobile` | 3000 | Flutter web application | `exposcholar-mobile:latest` |
| `db` | 5432 | PostgreSQL database | `postgres:15` |
| `redis` | 6379 | Redis cache and session store | `redis:7-alpine` |
| `nginx` | 80, 443 | Reverse proxy and static file server | `nginx:alpine` |

### Service Details

#### Server Service

**Image**: Built from `Dockerfile` in repository root

**Configuration**:
- **Base image**: `python:3.11-slim`
- **WSGI server**: Gunicorn with 4 workers
- **Health check**: `/health/` endpoint
- **Environment**: Development mode with debug enabled
- **Volumes**: Code mounted for hot-reload (development)

**Access**:
- Internal: `http://server:8000`
- External: `http://localhost:8000`
- Via Nginx: `http://localhost/` (API routes)

#### Mobile Service

**Image**: Built from `Dockerfile.mobile` in repository root

**Configuration**:
- **Base image**: `ubuntu:20.04`
- **Flutter version**: Latest stable
- **Web server**: Nginx serving compiled Flutter web app
- **Build**: Production build with optimizations

**Access**:
- Internal: `http://mobile:3000`
- External: `http://localhost:3000`
- Via Nginx: `http://localhost/` (web routes)

#### Database Service

**Image**: `postgres:15`

**Configuration**:
- **Database**: `exposcholar`
- **User**: `exposcholar`
- **Password**: Set via environment variable or `.env` file
- **Persistent volume**: `exposcholar_db_data`
- **Port**: 5432 (exposed for direct access)

**Access**:
- From host: `localhost:5432`
- From containers: `db:5432`
- Credentials: `exposcholar/exposcholar` (default, change in production)

#### Redis Service

**Image**: `redis:7-alpine`

**Configuration**:
- **Persistent volume**: `exposcholar_redis_data`
- **Port**: 6379 (exposed for direct access)
- **Memory limit**: Configurable via environment variables

**Access**:
- From host: `localhost:6379`
- From containers: `redis:6379`

#### Nginx Service

**Image**: `nginx:alpine`

**Configuration**:
- **Config file**: `nginx.conf` (mounted as volume)
- **Bot blocker**: Includes bot-blocker configurations from `../security/`
- **Honeypot**: Includes honeypot endpoints from `../security/`
- **Maintenance mode**: Supports maintenance page serving
- **Large uploads**: Configured for large file uploads (client_max_body_size)

**Access**:
- HTTP: `http://localhost/`
- HTTPS: `https://localhost/` (if certificates configured)

## Build Targets

### Development Builds

```bash
# Build all images
make docker-build

# Build server only
make docker-build-server

# Build mobile only
make docker-build-mobile

# Build with Docker Compose
make docker-compose-build
```

### Production Builds

```bash
# Build all production images
make docker-build-prod

# Build server production image
make docker-build-server-prod

# Build mobile production image
make docker-build-mobile-prod

# Build with Docker Compose (production)
make docker-compose-build-prod
```

**Production build differences**:
- Optimized layer caching
- Multi-stage builds for minimal image size
- Production dependencies only
- No development tools or debug symbols
- Security scanning enabled

## Docker Compose Configuration

### Development Mode

Default `docker-compose.yml` configuration:

- **Hot reload**: Code volumes mounted for live editing
- **Debug mode**: Django DEBUG=True enabled
- **Development dependencies**: Includes dev tools and debuggers
- **Logging**: Verbose logging enabled
- **Port exposure**: All service ports exposed to host

### Production Overrides

Use `docker-compose.prod.yml` for production-like testing:

```bash
docker-compose -f docker-compose.yml -f docker-compose.prod.yml up -d
```

Production overrides:
- **No volume mounts**: Uses containerized code
- **Production mode**: DEBUG=False, optimized settings
- **Resource limits**: CPU and memory constraints
- **Health checks**: Strict health check configuration
- **Logging**: Structured logging to files

## Nginx Configuration

### Features

The `nginx.conf` includes:

1. **Reverse proxy**: Routes requests to Django server and Flutter app
2. **Bot blocker**: Integrates bot-blocker rules from `../security/bot-blocker/`
3. **Honeypot**: Includes honeypot endpoints from `../security/honeypot/`
4. **Maintenance mode**: Supports serving maintenance page
5. **Large uploads**: `client_max_body_size 100M` for video uploads
6. **Gzip compression**: Enabled for text-based responses
7. **Caching**: Static file caching with appropriate headers
8. **Security headers**: X-Frame-Options, X-Content-Type-Options, etc.

### Customization

Edit `nginx.conf` to:
- Adjust upload size limits
- Modify caching behavior
- Add custom location blocks
- Configure SSL/TLS (for HTTPS testing)
- Update proxy timeouts

After changes, reload Nginx:

```bash
docker-compose exec nginx nginx -s reload
```

## Environment Variables

### Configuration via .env File

Create `.env` file in `infrastructure/docker/`:

```bash
# Database
POSTGRES_DB=exposcholar
POSTGRES_USER=exposcholar
POSTGRES_PASSWORD=your-secure-password

# Django
DJANGO_SECRET_KEY=your-secret-key
DJANGO_DEBUG=True
ALLOWED_HOSTS=localhost,127.0.0.1

# Redis
REDIS_PASSWORD=

# Nginx
NGINX_HOST=localhost
```

### Environment-Specific Overrides

Use `docker-compose.override.yml` (git-ignored) for local overrides:

```yaml
version: '3.8'
services:
  server:
    environment:
      - DJANGO_DEBUG=True
      - CUSTOM_SETTING=value
```

## Operational Procedures

### Starting Services

```bash
# Start all services in background
docker-compose up -d

# Start specific service
docker-compose up -d server

# Start with build
docker-compose up -d --build
```

### Stopping Services

```bash
# Stop all services
docker-compose down

# Stop and remove volumes (WARNING: deletes data)
docker-compose down -v

# Stop specific service
docker-compose stop server
```

### Viewing Logs

```bash
# All services
docker-compose logs -f

# Specific service
docker-compose logs -f server

# Last 100 lines
docker-compose logs --tail=100 server

# Since specific time
docker-compose logs --since 10m server
```

### Executing Commands

```bash
# Django management commands
docker-compose exec server python manage.py migrate
docker-compose exec server python manage.py createsuperuser

# Database access
docker-compose exec db psql -U exposcholar -d exposcholar

# Redis CLI
docker-compose exec redis redis-cli

# Shell access
docker-compose exec server /bin/bash
docker-compose exec mobile /bin/sh
```

### Database Operations

```bash
# Create migrations
docker-compose exec server python manage.py makemigrations

# Apply migrations
docker-compose exec server python manage.py migrate

# Load fixtures
docker-compose exec server python manage.py loaddata fixtures.json

# Database shell
docker-compose exec server python manage.py dbshell

# Backup database
docker-compose exec db pg_dump -U exposcholar exposcholar > backup.sql

# Restore database
docker-compose exec -T db psql -U exposcholar exposcholar < backup.sql
```

### Health Checks

```bash
# Server health
curl http://localhost:8000/health/
curl http://localhost:8000/api/

# Mobile app
curl http://localhost:3000/
curl -I http://localhost:3000/

# Database connectivity
docker-compose exec db pg_isready -U exposcholar

# Redis connectivity
docker-compose exec redis redis-cli ping
```

## Troubleshooting

### Build Failures

**Problem**: Docker build fails with dependency errors.

**Solutions**:
- Verify Dockerfile syntax: `docker build -f Dockerfile -t test .`
- Check base image availability: `docker pull python:3.11-slim`
- Review build logs for specific error messages
- Clear build cache: `docker builder prune`
- Verify network connectivity for package downloads

**Problem**: Build is slow or times out.

**Solutions**:
- Use Docker BuildKit: `DOCKER_BUILDKIT=1 docker build ...`
- Enable layer caching: Ensure Dockerfile uses proper layer ordering
- Use `.dockerignore` to exclude unnecessary files
- Build specific stages: `docker build --target <stage> ...`

### Service Startup Issues

**Problem**: Services fail to start or exit immediately.

**Solutions**:
- Check service logs: `docker-compose logs <service-name>`
- Verify container status: `docker-compose ps`
- Check for port conflicts: `netstat -tulpn | grep :8000`
- Review environment variables: `docker-compose config`
- Verify volume mounts: `docker-compose exec <service> ls -la /path`

**Problem**: Database connection errors.

**Solutions**:
- Verify database is running: `docker-compose ps db`
- Check database logs: `docker-compose logs db`
- Verify connection string in environment variables
- Test database connectivity: `docker-compose exec server python manage.py dbshell`
- Check database initialization: Review PostgreSQL logs for errors

### Port Conflicts

**Problem**: Cannot bind to ports (address already in use).

**Solutions**:
- Identify process using port:
  ```bash
  sudo netstat -tulpn | grep :8000
  sudo lsof -i :8000
  ```
- Stop conflicting service or change port in `docker-compose.yml`:
  ```yaml
  ports:
    - "8001:8000"  # Use different host port
  ```
- Kill process if needed: `sudo kill -9 <PID>`

### Volume Issues

**Problem**: Code changes not reflected in container.

**Solutions**:
- Verify volume mounts in `docker-compose.yml`
- Check file permissions: `ls -la` on host directory
- Restart service: `docker-compose restart server`
- Rebuild container: `docker-compose up -d --build server`

**Problem**: Permission errors in volumes.

**Solutions**:
- Fix ownership: `sudo chown -R $USER:$USER .`
- Use named volumes instead of bind mounts for data directories
- Check SELinux/AppArmor policies if on Linux

### Network Issues

**Problem**: Services cannot communicate.

**Solutions**:
- Verify services are on same network: `docker network ls`
- Test connectivity: `docker-compose exec server ping db`
- Check service names match DNS resolution
- Review `docker-compose.yml` network configuration

## Development Workflow

### Typical Development Cycle

1. **Start services**: `make docker-test` or `docker-compose up -d`

2. **Make code changes**: Edit files in repository (volumes mounted for
   hot-reload)

3. **Run migrations**: `docker-compose exec server python manage.py migrate`

4. **Test changes**: Access application at `http://localhost/`

5. **View logs**: `docker-compose logs -f server` to monitor application output

6. **Run tests**: `docker-compose exec server python manage.py test`

7. **Stop services**: `make docker-test-stop` or `docker-compose down`

### Code Hot-Reload

With volume mounts configured, code changes are automatically reflected:

- **Django**: Gunicorn reloads on code changes (if `--reload` flag enabled)
- **Flutter**: Rebuild required: `docker-compose restart mobile` or rebuild
  image

### Database Migrations

```bash
# Create migrations
docker-compose exec server python manage.py makemigrations

# Apply migrations
docker-compose exec server python manage.py migrate

# Show migration status
docker-compose exec server python manage.py showmigrations
```

### Testing

```bash
# Run all tests
docker-compose exec server python manage.py test

# Run specific test
docker-compose exec server python manage.py test apps.accounts.tests

# Run with coverage
docker-compose exec server python manage.py test --coverage
```

## Production Considerations

### Image Optimization

- Use multi-stage builds to minimize final image size
- Remove development dependencies in production builds
- Use `.dockerignore` to exclude unnecessary files
- Leverage layer caching by ordering Dockerfile instructions correctly

### Security

- Use non-root users in containers
- Scan images for vulnerabilities: `docker scan <image-name>`
- Keep base images updated
- Use specific image tags, not `latest`
- Rotate secrets and credentials regularly

### Resource Limits

Configure resource limits in `docker-compose.yml`:

```yaml
services:
  server:
    deploy:
      resources:
        limits:
          cpus: '2'
          memory: 2G
        reservations:
          cpus: '0.5'
          memory: 512M
```

### Monitoring

- Configure health checks for all services
- Set up logging aggregation
- Monitor container resource usage: `docker stats`
- Configure alerting for container failures

## Additional Resources

- **Docker Documentation**: https://docs.docker.com/
- **Docker Compose Documentation**: https://docs.docker.com/compose/
- **Dockerfile Best Practices**: https://docs.docker.com/develop/develop-images/dockerfile_best-practices/
- **Nginx Documentation**: https://nginx.org/en/docs/
- **PostgreSQL Docker Image**: https://hub.docker.com/_/postgres
- **Redis Docker Image**: https://hub.docker.com/_/redis

## Licensing

Unless otherwise noted, the contents of this directory are distributed under
the GNU General Public License version 3 or (at your option) any later version.
Refer to the root `LICENSE` file for complete licensing terms and conditions.

---

Copyright (C) 2025 ExpoScholar contributors.

This documentation is part of the ExpoScholar project, which is licensed under
the GNU General Public License v3.0 or later. See the LICENSE file in the
project root for full details.
