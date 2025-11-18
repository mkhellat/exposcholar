# Docker Configuration

This directory contains Docker build definitions and runtime configuration for
the ExpoScholar project. All documentation follows GNU/FSF conventions with a
focus on clarity, reproducibility, and technical depth.

## File Inventory

- `Dockerfile`: Django server image (Gunicorn-based) with Python 3.11
- `Dockerfile.mobile`: Flutter web build image with Ubuntu 20.04 base
- `docker-compose.yml`: Full Docker stack (PostgreSQL, Redis, Django, Flutter,
  Nginx)
- `nginx.conf`: Reverse proxy configuration (bot blocker, maintenance mode,
  honeypot, large upload tuning)
- `.dockerignore`: Ignore patterns for Docker build context (optional)

## Usage

### Makefile Targets (recommended)

```bash
# Build all Docker images
make docker-build

# Start full Docker testing environment
make docker-test

# Tail logs
make docker-test-logs

# Stop and clean environment
make docker-test-stop
make docker-clean
```

### Manual Docker Compose

```bash
# Development stack
docker-compose up -d
docker-compose logs -f
docker-compose down

# Production overrides
docker-compose -f docker-compose.prod.yml up -d
```

### Build Targets

```bash
# Base builds
make docker-build
make docker-build-server
make docker-build-mobile

# Production builds
make docker-build-prod
make docker-build-server-prod
make docker-build-mobile-prod

# Compose builds
make docker-compose-build
make docker-compose-build-prod
```

## Services

- `server`: Django app on port 8000
- `mobile`: Flutter web app on port 3000
- `db`: PostgreSQL on port 5432
- `redis`: Redis cache on port 6379
- `nginx`: Reverse proxy (HTTP/HTTPS termination, static/media hosting)

Service endpoints when running `make docker-test`:

- Server: http://localhost:8000
- Mobile: http://localhost:3000
- Database: localhost:5432

## Troubleshooting

### Build Failures

```bash
# Validate Dockerfile syntax
docker build -f Dockerfile -t exposcholar-server .

# Inspect Python dependencies
cat server/requirements/production.txt
```

### Service Startup

```bash
# View logs
docker-compose logs server
docker-compose logs mobile
docker-compose logs db

# Inspect container status
docker-compose ps
```

### Port Conflicts

```bash
sudo netstat -tulpn | grep :8000
sudo netstat -tulpn | grep :3000
sudo netstat -tulpn | grep :5432
```

## Health Checks

```bash
# Server
curl http://localhost:8000/health/
curl http://localhost:8000/api/

# Mobile
curl http://localhost:3000/
curl -I http://localhost:3000/

# Database
docker-compose exec db pg_isready -U exposcholar
docker-compose exec db psql -U exposcholar -d exposcholar -c "SELECT 1;"
```

## Documentation References

- `docs/infrastructure/DOCKER_TESTING_GUIDE.md`: Detailed Docker testing guide
- `docs/infrastructure/INFRASTRUCTURE_GUIDE.md`: Infrastructure overview

---

Copyright (C) 2025 ExpoScholar contributors.

This documentation is part of the ExpoScholar project, which is licensed under
the GNU General Public License v3.0 or later. See the LICENSE file in the
project root for full details.
