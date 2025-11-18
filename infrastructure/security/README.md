# Security Configuration

This directory contains security-oriented assets for ExpoScholar. It includes
bot blocking rules, honeypot endpoints, Kubernetes RBAC/pod security policies,
network policies, and hardened Nginx templates.

## File Inventory

- `bot-blocker/`: Nginx include files for bot/referrer/scanner control
- `honeypot/honeypot.conf`: Honeypot endpoints for malicious traffic logging
- `network-policies.yaml`: Kubernetes network policies (server, mobile,
  database, Redis, Nginx, monitoring)
- `pod-security-policies.yaml`: Legacy PSP definitions (if PSPs enabled)
- `rbac.yaml`: RBAC roles/bindings for security-critical components
- `nginx_exposcholar_config*.conf`: Hardened Nginx configs (standard, simple,
  optimized variants)

## Bot Blocker Usage

1. Mount `bot-blocker/` directory into Nginx container at
   `/etc/nginx/bot-blocker/`.
2. Include files in `nginx.conf` (already referenced in Docker Nginx config).
3. Update lists (`blacklist.conf`, `whitelist.conf`, etc.) as threats evolve.

## Honeypot

- `honeypot/honeypot.conf` defines fake endpoints that log suspicious traffic.
- Mount into Nginx at `/etc/nginx/honeypot/`.
- Review honeypot logs (`log_format honeypot`) for potential abuse sources.

## Kubernetes Policies

- `network-policies.yaml`: Restricts ingress/egress per component.
  Apply via:
  ```bash
  kubectl apply -f infrastructure/security/network-policies.yaml
  ```
- `pod-security-policies.yaml`: Use only if PSP admission is enabled.
- `rbac.yaml`: Grants least-privilege access for security controllers.

## Nginx Configurations

Three variants:
- `nginx_exposcholar_config.conf`: Default production configuration.
- `nginx_exposcholar_config_SIMPLE.conf`: Reduced feature set for low-resource
  environments.
- `nginx_exposcholar_config_OPTIMIZED.conf`: Additional caching/tuning.

Select the appropriate file and mount as `/etc/nginx/nginx.conf`.

## Best Practices

- Keep bot blocker lists current (update conf files regularly).
- Monitor honeypot logs and block abusive IPs upstream.
- Review network policies when adding new services.
- Store secrets (certificates, API keys) outside this directory.

## References

- `docs/infrastructure/SECURITY_GUIDE.md` (if available)
- Nginx security best practices
- Kubernetes network policy documentation

---

Copyright (C) 2025 ExpoScholar contributors.

This documentation is part of the ExpoScholar project, which is licensed
under the GNU General Public License v3.0 or later. See the LICENSE file in
the project root for full details.

