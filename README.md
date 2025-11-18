# ExpoScholar

ExpoScholar is an educational exhibition-management platform that pairs a
Django server with a Flutter mobile client. The repository demonstrates
modern build orchestration, offline-first workflows, and security-minded
infrastructure patterns. The current reference version is
**v0.9.3-beta+3**.

## Overview

- Django REST API with HTML5-only administrative UI (no JavaScript)
- Flutter app for booth/item capture, offline storage, and smart sync
- Automated setup script plus Makefile for repeatable environments
- Infrastructure examples spanning Docker, Kubernetes, monitoring,
  autoscaling, and security controls
- Test suites and tooling that illustrate practical QA workflows

## Architecture Snapshot

### Server
- Django 4.x, Django REST Framework, SQLite (dev) with pluggable DBs
- Authentication, subscription, audit logging, and admin workflows
- HTML5 native templates and CSS-only interactions

### Mobile
- Flutter 3.32+ with Provider-based state management
- SQLite persistence, background synchronization, and camera capture
- Configurable server endpoint, diagnostics panel, multiple build modes

### Infrastructure
- Dockerfiles for server and Flutter web, Compose-based dev stack
- Kubernetes manifests for deployments, services, ingress, autoscaling
- Monitoring bundle (Prometheus, Alertmanager, Grafana) and backup jobs
- Terraform blueprints for cloud environments

## Tooling

### Setup CLI (`./setup`)
- `./setup install` — full environment provisioning
- `./setup server` / `./setup mobile` — component-specific setup
- `./setup start-server`, `./setup start-mobile` — dev servers and QEMU
- `./setup build-apk`, `./setup build-aab`, `./setup build-ios` — release
  artifacts with optional obfuscation flags
- `./setup monitoring|autoscaling|security|backup|ci-cd` — infra helpers
- `./setup test-server`, `./setup test-mobile`, `./setup test` — test
  entry points with graceful handling of known Flutter WebSocket issues

### Makefile
- Mirrors the setup CLI for users who prefer GNU Make targets
- Adds Docker/Kubernetes testing (`make docker-test`, `make infra-test-k8s`)
- Provides lint/format, dependency refresh, and cleanup commands

## Getting Started

### Prerequisites
- Linux or macOS with bash, Git, and GNU Make
- Python 3.11+, pip, and virtualenv support
- Flutter SDK 3.32+, Java 17, Android SDK 36, Android NDK 27.0.12077973
- Optional: QEMU for Android VM testing, Xcode for iOS builds

### Quick Install
```bash
cd exposcholar
./setup install
```

### Granular Setup
```bash
./setup server
./setup mobile
```

### Using Make
```bash
make help
make setup
make test
```

### Android VM (optional)
Use the `./setup start-mobile` automation or follow the QEMU instructions
embedded in the setup script to create an Android x86 QCOW2 disk and boot
an emulator that listens on localhost ADB ports.

## Development Workflow

1. Install dependencies (`./setup install`).
2. Start services: `./setup start-server` and `./setup start-mobile`.
3. Access the web UI at `http://localhost:8000` and the API under
   `/api/`.
4. Build artifacts with the setup script or Makefile targets.
5. Follow the release checklist embedded in the tooling comments when
   preparing tagged builds.

## Testing

### Django
```bash
./setup test-server
# or
cd server && python manage.py test apps.accounts.tests apps.exposcholar.tests --verbosity=2
```

### Flutter
```bash
./setup test-mobile
# or
cd mobile && flutter test --verbose
```

When the Flutter harness encounters the known `WebSocketException`
flakiness, rerun `flutter analyze` or follow the manual widget testing
instructions in the mobile test utilities.

### Coverage
```bash
cd server && python manage.py test --coverage
cd mobile && flutter test --coverage
```

## Project Layout
```
exposcholar/
├── server/            # Django apps, config, requirements, templates
├── mobile/            # Flutter sources, platform folders, tests
├── infrastructure/    # Docker, Kubernetes, monitoring, Terraform, etc.
├── scripts/           # Setup, debug, deployment, utility scripts
├── tests/             # Server, mobile, and integration suites
├── Makefile           # Root orchestration targets
├── setup              # Guided CLI for installs and operations
└── README.md          # This file
```

## Infrastructure Highlights

- Docker build targets (`make docker-build*`) and Compose helpers for
  full-stack local runs
- Kubernetes resources for deployments, services, ingress, autoscaling,
  and network policies
- Monitoring stack manifests plus Alertmanager and Grafana dashboards
- Backup cron jobs and restoration scripts for PostgreSQL and Redis
- Terraform modules defining VPC, compute, and storage primitives

## Troubleshooting Tips

1. Run `./setup check` to validate prerequisites.
2. Use `./setup help` to confirm you are inside the repo root.
3. For Java or Android SDK mismatches, ensure Java 17 is active and the
   Android SDK/NDK versions match the listed requirements.
4. To recover from Flutter dependency issues, run `flutter clean` and
   `flutter pub get`, or simply re-run `./setup mobile`.
5. Emulator issues can often be resolved by `./setup stop-mobile` followed
   by `./setup start-mobile`, then inspecting `logs/qemu.log` if created.

## License and Purpose

ExpoScholar is distributed under the GNU GPLv3 with an **Additional
Restrictions** section that limits usage to non-commercial educational
activities and prohibits redistribution outside the terms in `LICENSE`.
Summary:

- Permitted: learning, teaching, research, QA, and personal experiments
- Prohibited: revenue-generating deployments, commercial services, and
  arbitrary redistribution of the source or derivatives

Refer to the `LICENSE` file for the authoritative language.

## Contributing

1. Fork the repository and create a topic branch.
2. Follow the established coding standards (PEP 8 for Python, Dart style
   guidelines with enhanced linting).
3. Run `cd mobile && ./tools/analyze_enhanced.sh comprehensive` and the
   relevant Django tests before sending patches.
4. Add or update tests when altering behavior.
5. Provide clear commit messages using the established convention
   (Overview, Details, Testing, Files, ≤72 chars per line).

## Support

- File reproducible issues with environment details and command output.
- Share troubleshooting logs produced by the setup or debug scripts.
- For licensing or collaboration questions, contact the ExpoScholar
  maintainers via the channels listed in project metadata.

## Educational Mission

ExpoScholar exists to provide a transparent, high-quality learning
artifact for students and researchers studying integrated web/mobile
systems. Every script, manifest, and configuration is written with the
intent to explain professional workflows while respecting the project’s
non-commercial charter. Contributions that reinforce clarity, accuracy,
and maintainability are always welcome.
