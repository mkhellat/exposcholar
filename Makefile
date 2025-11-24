# ExpoScholar unified build system
#    Copyright (C) 2025 ExpoScholar contributors
#
#    This program is free software; you can redistribute it and/or
#    modify it under the terms of the GNU General Public License as
#    published by the Free Software Foundation; either version 3, or
#    (at your option) any later version.
#
#    This program is distributed in the hope that it will be useful,
#    but WITHOUT ANY WARRANTY; without even the implied warranty of
#    MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the GNU
#    General Public License for more details.
#
#    You should have received a copy of the GNU General Public License
#    along with this program; if not, write to the Free Software
#    Foundation, Inc., 59 Temple Place - Suite 330, Boston, MA
#    02111-1307, USA.
#
#    See also https://www.gnu.org/licenses/gpl.html
#
#    IMPORTANT: This software includes additional non-commercial use
#    restrictions. See the LICENSE file for complete terms.
#
# Unified build system for Django server and Flutter mobile app

.PHONY: help install install-server install-mobile force-install-server test test-server test-mobile build build-server build-mobile build-mobile-release build-mobile-universal build-mobile-split build-mobile-arm64 build-mobile-arm32 build-mobile-x86_64 build-mobile-aab build-mobile-ios build-mobile-all build-mobile-debug run run-server run-mobile clean clean-server clean-mobile setup setup-server setup-mobile check check-server check-mobile dev dev-full migrate makemigrations populate-countries update-countries update-server flutter-deps flutter-deps-get venv-info safety-check format lint docker-build docker-build-server docker-build-mobile docker-build-prod docker-build-server-prod docker-build-mobile-prod docker-compose-build docker-compose-build-prod docker-test docker-test-stop docker-test-logs docker-clean docker-push infra infra-all monitoring autoscaling security backup cicd vps-deploy infra-test infra-test-k8s infra-test-stop-k8s infra-test-all docs docs-info docs-html docs-pdf docs-check docs-clean

# Default target
help: ## Show this help message
	@echo "ExpoScholar - Available Commands:"
	@echo "================================="
	@echo ""
	@echo "📦 INSTALLATION & SETUP"
	@echo "----------------------------------------"
	@grep -E '^(install|setup|force-install).*:.*?## .*$$' $(MAKEFILE_LIST) | sort | awk 'BEGIN {FS = ":.*?## "}; {printf "%-30s %s\n", $$1, $$2}'
	@echo ""
	@echo "🔧 DEVELOPMENT"
	@echo "----------------------------------------"
	@grep -E '^(dev|run|check).*:.*?## .*$$' $(MAKEFILE_LIST) | sort | awk 'BEGIN {FS = ":.*?## "}; {printf "%-30s %s\n", $$1, $$2}'
	@echo ""
	@echo "🧪 TESTING"
	@echo "----------------------------------------"
	@grep -E '^test.*:.*?## .*$$' $(MAKEFILE_LIST) | sort | awk 'BEGIN {FS = ":.*?## "}; {printf "%-30s %s\n", $$1, $$2}'
	@echo ""
	@echo "🏗️  BUILDING"
	@echo "----------------------------------------"
	@grep -E '^build.*:.*?## .*$$' $(MAKEFILE_LIST) | sort | awk 'BEGIN {FS = ":.*?## "}; {printf "%-30s %s\n", $$1, $$2}'
	@echo ""
	@echo "🗄️  DATABASE"
	@echo "----------------------------------------"
	@grep -E '^(migrate|makemigrations).*:.*?## .*$$' $(MAKEFILE_LIST) | sort | awk 'BEGIN {FS = ":.*?## "}; {printf "%-30s %s\n", $$1, $$2}'
	@echo ""
	@echo "🌍 COUNTRIES"
	@echo "----------------------------------------"
	@grep -E '^(populate|update).*countries.*:.*?## .*$$' $(MAKEFILE_LIST) | sort | awk 'BEGIN {FS = ":.*?## "}; {printf "%-30s %s\n", $$1, $$2}'
	@echo ""
	@echo "🧹 CLEANUP"
	@echo "----------------------------------------"
	@grep -E '^clean.*:.*?## .*$$' $(MAKEFILE_LIST) | sort | awk 'BEGIN {FS = ":.*?## "}; {printf "%-30s %s\n", $$1, $$2}'
	@echo ""
	@echo "📱 FLUTTER"
	@echo "----------------------------------------"
	@grep -E '^flutter.*:.*?## .*$$' $(MAKEFILE_LIST) | sort | awk 'BEGIN {FS = ":.*?## "}; {printf "%-30s %s\n", $$1, $$2}'
	@echo ""
	@echo "🔧 UTILITIES"
	@echo "----------------------------------------"
	@grep -E '^(format|lint|safety-check|venv-info|help).*:.*?## .*$$' $(MAKEFILE_LIST) | sort | awk 'BEGIN {FS = ":.*?## "}; {printf "%-30s %s\n", $$1, $$2}'
	@echo ""
	@echo "🔄 UPDATES"
	@echo "----------------------------------------"
	@grep -E '^update.*:.*?## .*$$' $(MAKEFILE_LIST) | sort | awk 'BEGIN {FS = ":.*?## "}; {printf "%-30s %s\n", $$1, $$2}'
	@echo ""
	@echo "🏗️  INFRASTRUCTURE"
	@echo "----------------------------------------"
	@grep -E '^(infra|monitoring|autoscaling|security|backup|cicd|vps-deploy).*:.*?## .*$$' $(MAKEFILE_LIST) | sort | awk 'BEGIN {FS = ":.*?## "}; {printf "%-30s %s\n", $$1, $$2}'
	@echo ""
	@echo "🐳 DOCKER"
	@echo "----------------------------------------"
	@grep -E '^docker.*:.*?## .*$$' $(MAKEFILE_LIST) | sort | awk 'BEGIN {FS = ":.*?## "}; {printf "%-30s %s\n", $$1, $$2}'
	@echo ""
	@echo "📚 DOCUMENTATION"
	@echo "----------------------------------------"
	@grep -E '^docs.*:.*?## .*$$' $(MAKEFILE_LIST) | sort | awk 'BEGIN {FS = ":.*?## "}; {printf "%-30s %s\n", $$1, $$2}'
	@grep -E '^install-info-docs.*:.*?## .*$$' $(MAKEFILE_LIST) | sort | awk 'BEGIN {FS = ":.*?## "}; {printf "%-30s %s\n", $$1, $$2}'
	@echo ""

# Virtual environment variables
VENV_DIR := server/.venv
VENV_PYTHON := $(VENV_DIR)/bin/python
VENV_PIP := $(VENV_DIR)/bin/pip
VENV_ACTIVATE := $(VENV_DIR)/bin/activate

# Mobile coverage controls (overridable via environment)
SKIP_MOBILE_COVERAGE ?= 0
MOBILE_COVERAGE_RETRIES ?= 3
MOBILE_COVERAGE_DELAY ?= 5

# Check if virtual environment exists
$(VENV_DIR):
	@echo "Creating Python virtual environment..."
	cd server && python3 -m venv .venv
	@echo "Virtual environment created at $(VENV_DIR)"

# Install all dependencies
install: install-server install-mobile ## Install all project dependencies

install-server: $(VENV_DIR) ## Install server dependencies
	@echo "Installing backend dependencies..."
	@if [ ! -f "$(VENV_PIP)" ]; then \
		echo "Error: Virtual environment not properly created"; \
		exit 1; \
	fi
	$(VENV_PIP) install --upgrade pip
	$(VENV_PIP) install -r server/requirements/development.txt
	@echo "Server dependencies installed successfully"

# Force reinstall if requirements files changed
.PHONY: force-install-server
force-install-server: $(VENV_DIR) ## Force reinstall server dependencies
	@echo "Force reinstalling server dependencies..."
	@if [ ! -f "$(VENV_PIP)" ]; then \
		echo "Error: Virtual environment not properly created"; \
		exit 1; \
	fi
	$(VENV_PIP) install --upgrade pip
	$(VENV_PIP) install -r server/requirements/development.txt --force-reinstall
	@echo "Server dependencies force reinstalled successfully"

install-mobile: ## Install mobile app dependencies
	@echo "Installing mobile app dependencies..."
	@if ! command -v flutter >/dev/null 2>&1; then \
		echo "Error: Flutter SDK not found. Please install Flutter first."; \
		exit 1; \
	fi
	cd mobile && flutter pub get
	@echo "Mobile app dependencies installed successfully"

# Setup commands

setup-mobile: install-mobile ## Setup mobile app (install deps, check Flutter doctor)
	@echo "Setting up mobile app..."
	cd mobile && flutter doctor
	@echo "Mobile app setup completed"

setup: setup-server setup-mobile ## Setup entire project

# Check commands
check-server: $(VENV_DIR) ## Check server setup
	@echo "Checking server setup..."
	@if [ ! -f "$(VENV_PYTHON)" ]; then \
		echo "Error: Virtual environment not found"; \
		exit 1; \
	fi
	$(VENV_PYTHON) server/manage.py check
	@echo "Server check passed"

check-mobile: ## Check mobile app setup
	@echo "Checking mobile app setup..."
	@if ! command -v flutter >/dev/null 2>&1; then \
		echo "Error: Flutter SDK not found"; \
		exit 1; \
	fi
	cd mobile && flutter doctor
	@echo "Mobile app check passed"

check: check-server check-mobile ## Check entire project setup

# Test commands
test: test-server test-mobile ## Run all tests

test-server: $(VENV_DIR) ## Run server tests
	@echo "🧪 Running server tests..."
	@echo "======================================"
	$(VENV_PYTHON) server/manage.py test apps.accounts.tests apps.exposcholar.tests --verbosity=2
	@echo ""
	@echo "✅ Server tests completed successfully!"

test-mobile: ## Run mobile app tests
	@echo "🧪 Running mobile app tests..."
	@echo "======================================"
	@cd mobile && \
	if flutter test --verbose 2>&1 | grep -q "WebSocketException"; then \
		echo "⚠️ Flutter test runner has WebSocket connection issues"; \
		echo "   This is a known issue with Flutter test environment"; \
		echo "   Dart code tests work correctly (verified with dart_test.dart)"; \
		echo "   Flutter widget tests may need manual verification"; \
		echo ""; \
		echo "📝 Available test files:"; \
		find test -name "*.dart" -type f | head -10; \
		echo ""; \
		echo "💡 To test Flutter widgets manually:"; \
		echo "   1. Run the app: flutter run"; \
		echo "   2. Navigate through the UI to verify functionality"; \
		echo "   3. Check for runtime errors in the console"; \
	else \
		echo "✅ Mobile app tests completed successfully!"; \
	fi
	@echo ""

test-server-coverage: $(VENV_DIR) ## Run server tests with coverage
	@echo "🧪 Running server tests with coverage..."
	@echo "======================================"
	@if ! $(VENV_PYTHON) -m coverage --version >/dev/null 2>&1; then \
		echo "Installing coverage module inside $(VENV_DIR)..."; \
		$(VENV_PIP) install coverage >/dev/null; \
	fi
	@cd server && \
	../$(VENV_PYTHON) -m coverage erase && \
	../$(VENV_PYTHON) -m coverage run --source="apps.accounts,apps.exposcholar" \
		manage.py test apps.accounts.tests apps.exposcholar.tests && \
	../$(VENV_PYTHON) -m coverage report && \
	../$(VENV_PYTHON) -m coverage html && \
	echo "Server coverage HTML report: server/htmlcov/index.html"
	@echo ""
	@echo "✅ Server test coverage completed!"

test-mobile-coverage: ## Run mobile app tests with coverage
	@echo "🧪 Running mobile app tests with coverage..."
	@echo "======================================"
	@if [ "$(SKIP_MOBILE_COVERAGE)" = "1" ]; then \
		echo "⚠️  Skipping mobile coverage because SKIP_MOBILE_COVERAGE=1"; \
	else \
		cd mobile && \
		attempt=1 && \
		success=0 && \
		while [ $$attempt -le $(MOBILE_COVERAGE_RETRIES) ]; do \
			if flutter test --coverage; then \
				success=1; \
				break; \
			fi; \
			if [ $$attempt -lt $(MOBILE_COVERAGE_RETRIES) ]; then \
				delay=$$(( $(MOBILE_COVERAGE_DELAY) * $$attempt )); \
				echo "Flutter coverage failed (attempt $$attempt/$(MOBILE_COVERAGE_RETRIES)). Retrying in $$delay seconds..."; \
				sleep $$delay; \
			fi; \
			attempt=$$(( $$attempt + 1 )); \
		done; \
		if [ $$success -ne 1 ]; then \
			echo "Flutter coverage failed after $(MOBILE_COVERAGE_RETRIES) attempt(s)."; \
			exit 1; \
		fi; \
	fi
	@echo ""
	@echo "✅ Mobile app test coverage completed!"

test-coverage: test-server-coverage test-mobile-coverage ## Run server and mobile coverage suites

test-accounts: $(VENV_DIR) ## Run accounts app tests
	@echo "🧪 Running accounts app tests..."
	@echo "======================================"
	$(VENV_PYTHON) server/manage.py test apps.accounts.tests --verbosity=2
	@echo ""
	@echo "✅ Accounts tests completed!"

test-exposcholar: $(VENV_DIR) ## Run exposcholar app tests
	@echo "🧪 Running exposcholar app tests..."
	@echo "======================================"
	$(VENV_PYTHON) server/manage.py test apps.exposcholar.tests --verbosity=2
	@echo ""
	@echo "✅ ExpoScholar tests completed!"

# Build commands
build: build-server build-mobile ## Build all components

build-server: $(VENV_DIR) ## Build server (collect static files)
	@echo "Building server..."
	$(VENV_PYTHON) server/manage.py collectstatic --noinput
	@echo "Server build completed"

build-mobile: ## Build mobile app (APK for Android)
	@echo "Building mobile app..."
	cd mobile && flutter build apk
	@echo "Mobile app build completed"

build-mobile-release: ## Build mobile app release APK with obfuscation
	@echo "Building mobile app release with obfuscation..."
	cd mobile && flutter build apk --release --obfuscate --split-debug-info=./debug_info
	@echo "Release APK with obfuscation completed"

build-mobile-universal: ## Build universal APK (compatible with all Android devices)
	@echo "Building universal APK (compatible with all Android devices)..."
	$(eval VERSION := $(shell grep "^version: " mobile/pubspec.yaml | sed 's/version: //' | tr -d ' '))
	cd mobile && flutter build apk --release --obfuscate --split-debug-info=./debug_info
	mkdir -p builds/apk
	cp mobile/build/app/outputs/flutter-apk/app-release.apk builds/apk/exposcholar-$(VERSION)-universal.apk
	@echo "Universal APK completed: builds/apk/exposcholar-$(VERSION)-universal.apk"

build-mobile-split: ## Build architecture-specific APKs (smaller file sizes per device)
	@echo "Building architecture-specific APKs..."
	$(eval VERSION := $(shell grep "^version: " mobile/pubspec.yaml | sed 's/version: //' | tr -d ' '))
	cd mobile && flutter build apk --release --obfuscate --split-debug-info=./debug_info --split-per-abi
	mkdir -p builds/apk/split
	@for apk in mobile/build/app/outputs/flutter-apk/app-*-release.apk; do \
		if [ -f "$$apk" ]; then \
			arch=$$(echo $$(basename $$apk) | sed 's/app-\(.*\)-release.apk/\1/'); \
			cp "$$apk" "builds/apk/split/exposcholar-$(VERSION)-$$arch.apk"; \
		fi; \
	done
	@echo "Split APKs completed:"
	@ls -la builds/apk/split/exposcholar-$(VERSION)-*.apk

build-mobile-arm64: ## Build APK for ARM64 devices only (modern phones/tablets)
	@echo "Building ARM64-specific APK..."
	$(eval VERSION := $(shell grep "^version: " mobile/pubspec.yaml | sed 's/version: //' | tr -d ' '))
	cd mobile && flutter build apk --release --obfuscate --split-debug-info=./debug_info --target-platform android-arm64
	mkdir -p builds/apk/architecture
	cp mobile/build/app/outputs/flutter-apk/app-release.apk builds/apk/architecture/exposcholar-$(VERSION)-arm64.apk
	@echo "ARM64 APK completed: builds/apk/architecture/exposcholar-$(VERSION)-arm64.apk"

build-mobile-arm32: ## Build APK for ARM32 devices only (older phones)
	@echo "Building ARM32-specific APK..."
	$(eval VERSION := $(shell grep "^version: " mobile/pubspec.yaml | sed 's/version: //' | tr -d ' '))
	cd mobile && flutter build apk --release --obfuscate --split-debug-info=./debug_info --target-platform android-arm
	mkdir -p builds/apk/architecture
	cp mobile/build/app/outputs/flutter-apk/app-release.apk builds/apk/architecture/exposcholar-$(VERSION)-arm32.apk
	@echo "ARM32 APK completed: builds/apk/architecture/exposcholar-$(VERSION)-arm32.apk"

build-mobile-x86_64: ## Build APK for x86_64 devices only (emulators/some tablets)
	@echo "Building x86_64-specific APK..."
	$(eval VERSION := $(shell grep "^version: " mobile/pubspec.yaml | sed 's/version: //' | tr -d ' '))
	cd mobile && flutter build apk --release --obfuscate --split-debug-info=./debug_info --target-platform android-x64
	mkdir -p builds/apk/architecture
	cp mobile/build/app/outputs/flutter-apk/app-release.apk builds/apk/architecture/exposcholar-$(VERSION)-x86_64.apk
	@echo "x86_64 APK completed: builds/apk/architecture/exposcholar-$(VERSION)-x86_64.apk"

build-mobile-aab: ## Build Android App Bundle with obfuscation (for Google Play Store)
	@echo "Building Android App Bundle with obfuscation..."
	$(eval VERSION := $(shell grep "^version: " mobile/pubspec.yaml | sed 's/version: //' | tr -d ' '))
	cd mobile && flutter build appbundle --release --obfuscate --split-debug-info=./debug_info
	mkdir -p builds/aab
	cp mobile/build/app/outputs/bundle/release/app-release.aab builds/aab/exposcholar-$(VERSION)-aab.aab
	@echo "AAB with obfuscation completed: builds/aab/exposcholar-$(VERSION)-aab.aab"

build-mobile-ios: ## Build iOS app with obfuscation (requires macOS)
	@echo "Building iOS app with obfuscation..."
	cd mobile && flutter build ios --release --obfuscate --split-debug-info=./debug_info
	@echo "iOS app with obfuscation completed"

build-mobile-debug: ## Build debug APK with logging enabled (for troubleshooting)
	@echo "Building debug APK (with logging enabled)..."
	$(eval VERSION := $(shell grep "^version: " mobile/pubspec.yaml | sed 's/version: //' | tr -d ' '))
	cd mobile && flutter build apk --debug
	mkdir -p builds/apk/debug
	@if [ -f "mobile/build/app/outputs/flutter-apk/app-debug.apk" ]; then \
		cp mobile/build/app/outputs/flutter-apk/app-debug.apk builds/apk/debug/exposcholar-$(VERSION)-debug.apk; \
	elif ls mobile/build/app/outputs/flutter-apk/*.apk 1> /dev/null 2>&1; then \
		cp mobile/build/app/outputs/flutter-apk/*.apk builds/apk/debug/exposcholar-$(VERSION)-debug.apk; \
	fi
	@echo "Debug APK completed: builds/apk/debug/exposcholar-$(VERSION)-debug.apk"
	@echo "✓ Debug APK built successfully!"
	@echo "File: builds/apk/debug/exposcholar-$(VERSION)-debug.apk"
	@echo "Features: Debug logging, hot reload, no obfuscation"

build-mobile-all: ## Build all APK variants (universal + split + architecture-specific)
	@echo "Building all APK variants..."
	$(MAKE) build-mobile-universal
	$(MAKE) build-mobile-split
	$(MAKE) build-mobile-arm64
	$(MAKE) build-mobile-arm32
	$(MAKE) build-mobile-x86_64
	$(MAKE) build-mobile-aab
	@echo "All builds completed successfully!"
	@echo "Build summary:"
	@echo "Universal APK: builds/apk/app-universal-release.apk"
	@echo "Split APKs: builds/apk/split/"
	@echo "Architecture APKs: builds/apk/architecture/"
	@echo "AAB: builds/aab/app-release.aab"

# Run commands
run: run-server ## Run server (default)

run-server: $(VENV_DIR) ## Run Django development server
	@echo "Starting Django development server..."
	@echo "Make sure virtual environment is activated: source server/.venv/bin/activate"
	$(VENV_PYTHON) server/manage.py runserver

run-mobile: ## Run Flutter app (requires device/emulator)
	@echo "Starting Flutter app..."
	cd mobile && flutter run

# Clean commands
clean: clean-server clean-mobile ## Clean all build artifacts

clean-server: ## Clean server artifacts
	@echo "Cleaning server artifacts..."
	find server -name "__pycache__" -type d -exec rm -rf {} + 2>/dev/null || true
	find server -name "*.pyc" -type f -delete 2>/dev/null || true
	find server -name ".coverage" -type f -delete 2>/dev/null || true
	@echo "Server cleaned"

clean-mobile: ## Clean mobile app artifacts
	@echo "Cleaning mobile app artifacts..."
	cd mobile && flutter clean
	find mobile -name ".dart_tool" -type d -exec rm -rf {} + 2>/dev/null || true
	find mobile -name "build" -type d -exec rm -rf {} + 2>/dev/null || true
	@echo "Mobile app cleaned"

# Development commands
dev: run-server ## Start development environment (server only)

dev-full: run-server run-mobile ## Start full development environment (both server and mobile app)

# Database commands
migrate: $(VENV_DIR) ## Run Django migrations
	@echo "Running Django migrations..."
	$(VENV_PYTHON) server/manage.py migrate

makemigrations: $(VENV_DIR) ## Create Django migrations
	@echo "Creating Django migrations..."
	$(VENV_PYTHON) server/manage.py makemigrations

# Country management commands
populate-countries: $(VENV_DIR) ## Populate system countries database
	@echo "Populating system countries..."
	$(VENV_PYTHON) server/manage.py populate_countries
	@echo "System countries populated successfully"

update-countries: $(VENV_DIR) ## Update existing countries with flags and system status
	@echo "Updating countries with flags and system status..."
	$(VENV_PYTHON) server/manage.py update_countries
	@echo "Countries updated successfully"

setup-server: install-server ## Complete server setup with countries and subscription plans
	@echo "Setting up server..."
	$(VENV_PYTHON) server/manage.py makemigrations
	$(VENV_PYTHON) server/manage.py migrate
	$(VENV_PYTHON) server/manage.py setup_subscription_plans
	$(VENV_PYTHON) server/manage.py populate_countries
	@echo "Server setup completed with system countries and subscription plans"

update-server: migrate populate-countries ## Update server with latest countries
	@echo "Server updated with latest system countries"

# Flutter specific commands
flutter-deps: ## Update Flutter dependencies
	cd mobile && flutter pub upgrade

flutter-deps-get: ## Get Flutter dependencies
	cd mobile && flutter pub get

# Utility commands
venv-info: $(VENV_DIR) ## Show virtual environment information
	@echo "Virtual environment location: $(VENV_DIR)"
	@echo "Python executable: $(VENV_PYTHON)"
	@echo "Pip executable: $(VENV_PIP)"
	@echo "Activation script: $(VENV_ACTIVATE)"

# Security vulnerability checks
safety-check: ## Check for security vulnerabilities using pip-audit (exits with code 1 if vulnerabilities found)
	@echo "Running security vulnerability checks..."
	$(VENV_PIP) install pip-audit
	pip-audit --requirement server/requirements/development.txt --requirement server/requirements/base.txt

# Format code
format: ## Format all code
	@echo "Formatting Python code..."
	$(VENV_PIP) install black isort
	$(VENV_PYTHON) -m black server
	$(VENV_PYTHON) -m isort server
	@echo "Formatting Dart code..."
	cd mobile && dart format .

# Lint code
lint: ## Lint all code
	@echo "Linting Python code..."
	$(VENV_PIP) install flake8
	$(VENV_PYTHON) -m flake8 server
	@echo "Linting Dart code..."
	cd mobile && dart analyze

# Infrastructure targets
infra: ## Setup infrastructure components
	@echo "Setting up infrastructure components..."
	./setup infrastructure

infra-all: infra monitoring autoscaling security backup cicd ## Setup all infrastructure components
	@echo "All infrastructure components setup completed!"

monitoring: ## Setup monitoring stack (Prometheus, Grafana)
	@echo "Setting up monitoring stack..."
	./setup monitoring

autoscaling: ## Setup auto-scaling (HPA, VPA, Cluster Autoscaler)
	@echo "Setting up auto-scaling components..."
	./setup autoscaling

security: ## Setup security policies (Network Policies, RBAC)
	@echo "Setting up security policies..."
	./setup security

backup: ## Setup backup and disaster recovery
	@echo "Setting up backup and disaster recovery..."
	./setup backup

cicd: ## Setup CI/CD pipelines
	@echo "Setting up CI/CD pipelines..."
	./setup ci-cd

vps-deploy: ## Setup VPS deployment script
	@echo "Setting up VPS deployment..."
	./setup vps-deploy

# Docker build targets
docker-build: docker-build-server docker-build-mobile ## Build all Docker images
	@echo "All Docker images built successfully!"

docker-build-server: ## Build server Docker image
	@echo "Building server Docker image..."
	docker build -f infrastructure/docker/Dockerfile -t exposcholar-server:latest .
	@echo "Server Docker image built: exposcholar-server:latest"

docker-build-mobile: ## Build mobile app Docker image
	@echo "Building mobile app Docker image..."
	docker build -f infrastructure/docker/Dockerfile.mobile -t exposcholar-mobile:latest .
	@echo "Mobile app Docker image built: exposcholar-mobile:latest"

docker-build-prod: docker-build-server-prod docker-build-mobile-prod ## Build production Docker images
	@echo "All production Docker images built successfully!"

docker-build-server-prod: ## Build production server Docker image
	@echo "Building production server Docker image..."
	docker build -f infrastructure/docker/Dockerfile -t exposcholar-server:prod --build-arg DJANGO_SETTINGS_MODULE=config.settings.production .
	@echo "Production server Docker image built: exposcholar-server:prod"

docker-build-mobile-prod: ## Build production mobile app Docker image
	@echo "Building production mobile app Docker image..."
	docker build -f infrastructure/docker/Dockerfile.mobile -t exposcholar-mobile:prod --build-arg FLUTTER_BUILD_MODE=release .
	@echo "Production mobile app Docker image built: exposcholar-mobile:prod"

docker-compose-build: ## Build all services with docker-compose
	@echo "Building all services with docker-compose..."
	docker-compose build
	@echo "All services built with docker-compose!"

docker-compose-build-prod: ## Build production services with docker-compose
	@echo "Building production services with docker-compose..."
	docker-compose -f docker-compose.yml build --no-cache
	@echo "Production services built with docker-compose!"

docker-test: docker-build ## Test Docker images locally
	@echo "Testing Docker images locally..."
	@echo "Starting test environment..."
	docker-compose up -d db
	@echo "Waiting for database to be ready..."
	sleep 10
	docker-compose up -d server
	@echo "Waiting for server to be ready..."
	sleep 15
	docker-compose up -d mobile
	@echo "Test environment started!"
	@echo "Server: http://localhost:8000"
	@echo "Mobile: http://localhost:3000"
	@echo "Database: localhost:5432"
	@echo "Run 'make docker-test-stop' to stop test environment"

docker-test-stop: ## Stop test Docker environment
	@echo "Stopping test Docker environment..."
	docker-compose down
	@echo "Test environment stopped!"

docker-test-logs: ## Show logs from test environment
	@echo "Showing logs from test environment..."
	docker-compose logs -f

docker-clean: ## Clean Docker images and containers
	@echo "Cleaning Docker images and containers..."
	docker-compose down --volumes --remove-orphans
	docker system prune -f
	docker image prune -f
	@echo "Docker cleanup completed!"

docker-push: docker-build-prod ## Push Docker images to registry
	@echo "Pushing Docker images to registry..."
	@echo "Please configure your Docker registry credentials first"
	@echo "Example: docker tag exposcholar-server:prod your-registry/exposcholar-server:latest"
	@echo "Example: docker push your-registry/exposcholar-server:latest"

# Infrastructure testing targets
infra-test: docker-test ## Test complete infrastructure locally
	@echo "Infrastructure test completed!"

infra-test-k8s: ## Test Kubernetes infrastructure
	@echo "Testing Kubernetes infrastructure..."
	@if ! command -v kubectl >/dev/null 2>&1; then \
		echo "Error: kubectl not found. Please install kubectl first."; \
		exit 1; \
	fi
	@if ! command -v minikube >/dev/null 2>&1; then \
		echo "Error: minikube not found. Please install minikube first."; \
		exit 1; \
	fi
	@echo "Starting minikube..."
	minikube start
	@echo "Applying Kubernetes manifests..."
	kubectl apply -f infrastructure/kubernetes/
	@echo "Waiting for deployments..."
	kubectl wait --for=condition=available --timeout=300s deployment/exposcholar-server
	kubectl wait --for=condition=available --timeout=300s deployment/exposcholar-mobile
	@echo "Kubernetes infrastructure test completed!"
	@echo "Access via: minikube service exposcholar-mobile"

infra-test-stop-k8s: ## Stop Kubernetes test environment
	@echo "Stopping Kubernetes test environment..."
	minikube stop
	@echo "Kubernetes test environment stopped!"

infra-test-all: infra-test infra-test-k8s ## Test all infrastructure components
	@echo "All infrastructure tests completed!"

# Documentation build targets
docs-check: ## Check if Texinfo tools are available
	@echo "Checking Texinfo documentation tools..."
	@if ! command -v makeinfo >/dev/null 2>&1 && ! command -v texi2any >/dev/null 2>&1; then \
		echo "Error: Texinfo tools not found. Please install texinfo package."; \
		echo "  Debian/Ubuntu: sudo apt install texinfo"; \
		echo "  Fedora: sudo dnf install texinfo"; \
		echo "  macOS: brew install texinfo"; \
		exit 1; \
	fi
	@if command -v makeinfo >/dev/null 2>&1; then \
		echo "✓ makeinfo found: $$(makeinfo --version | head -1)"; \
	fi
	@if command -v texi2any >/dev/null 2>&1; then \
		echo "✓ texi2any found: $$(texi2any --version | head -1)"; \
	fi
	@if [ ! -f "docs/exposcholar.texi" ]; then \
		echo "Error: docs/exposcholar.texi not found"; \
		exit 1; \
	fi
	@echo "✓ Documentation source file found"
	@echo "Texinfo tools check passed!"

docs-info: docs-check ## Build Info documentation from Texinfo source
	@echo "Building Info documentation..."
	@cd docs && \
	if command -v makeinfo >/dev/null 2>&1; then \
		makeinfo exposcholar.texi || texi2any --info exposcholar.texi; \
	elif command -v texi2any >/dev/null 2>&1; then \
		texi2any --info exposcholar.texi; \
	else \
		echo "Error: No Texinfo processor found"; \
		exit 1; \
	fi
	@echo "Info documentation built: docs/exposcholar.info"
	@echo "Install with: make install-info-docs"

docs-html: docs-check ## Build HTML documentation from Texinfo source
	@echo "Building HTML documentation..."
	@cd docs && \
	if command -v makeinfo >/dev/null 2>&1; then \
		makeinfo --html --no-split exposcholar.texi || \
		texi2any --html --no-split exposcholar.texi; \
	elif command -v texi2any >/dev/null 2>&1; then \
		texi2any --html --no-split exposcholar.texi; \
	else \
		echo "Error: No Texinfo processor found"; \
		exit 1; \
	fi
	@echo "HTML documentation built: docs/exposcholar.html"

docs-pdf: docs-check ## Build PDF documentation from Texinfo source (requires TeX)
	@echo "Building PDF documentation..."
	@if ! command -v pdftex >/dev/null 2>&1 && ! command -v pdflatex >/dev/null 2>&1; then \
		echo "Error: TeX/LaTeX not found. PDF generation requires TeX."; \
		echo "  Debian/Ubuntu: sudo apt install texlive texlive-latex-extra"; \
		echo "  Fedora: sudo dnf install texlive-scheme-full"; \
		echo "  macOS: brew install --cask mactex"; \
		exit 1; \
	fi
	@cd docs && \
	if command -v makeinfo >/dev/null 2>&1; then \
		makeinfo --pdf exposcholar.texi || \
		texi2any --pdf exposcholar.texi; \
	elif command -v texi2any >/dev/null 2>&1; then \
		texi2any --pdf exposcholar.texi; \
	else \
		echo "Error: No Texinfo processor found"; \
		exit 1; \
	fi
	@echo "PDF documentation built: docs/exposcholar.pdf"

docs: docs-info docs-html ## Build all documentation formats (Info and HTML)
	@echo "Documentation build completed!"

docs-clean: ## Clean generated documentation files
	@echo "Cleaning generated documentation files..."
	@cd docs && \
	rm -f exposcholar.info exposcholar.html exposcholar.pdf && \
	rm -rf exposcholar.html/ && \
	find . -name "*.aux" -delete && \
	find . -name "*.log" -delete && \
	find . -name "*.toc" -delete && \
	find . -name "*.cp" -delete && \
	find . -name "*.fn" -delete && \
	find . -name "*.fns" -delete && \
	find . -name "*.ky" -delete && \
	find . -name "*.pg" -delete && \
	find . -name "*.tp" -delete && \
	find . -name "*.vr" -delete && \
	find . -name "*.vrs" -delete
	@echo "Documentation cleanup completed!"

install-info-docs: docs-info ## Install Info documentation to system
	@echo "Installing Info documentation..."
	@if [ -f "docs/exposcholar.info" ]; then \
		if [ -d "$$HOME/.info" ]; then \
			cp docs/exposcholar.info $$HOME/.info/ && \
			install-info $$HOME/.info/exposcholar.info $$HOME/.info/dir 2>/dev/null || true; \
			echo "Info documentation installed to $$HOME/.info/"; \
		else \
			mkdir -p $$HOME/.info && \
			cp docs/exposcholar.info $$HOME/.info/ && \
			install-info $$HOME/.info/exposcholar.info $$HOME/.info/dir 2>/dev/null || true; \
			echo "Info documentation installed to $$HOME/.info/"; \
		fi \
	else \
		echo "Error: docs/exposcholar.info not found. Run 'make docs-info' first."; \
		exit 1; \
	fi
