# Kubernetes Configuration

This directory contains Kubernetes manifests for deploying ExpoScholar on a
cluster. Documentation follows GNU/FSF guidelines for clarity and accuracy.

## File Inventory

- `namespace.yaml`: Namespace definition
- `configmap.yaml`: Application configuration (non-secret)
- `secrets.yaml`: Secret templates (replace with Base64 values)
- `deployment.yaml`: Django server deployment
- `service.yaml`: ClusterIP service exposing the server
- `ingress.yaml`: Ingress routing for web/API hosts

## Prerequisites

- Kubernetes cluster with kubectl access
- Cert-manager (for TLS issuer references)
- Nginx ingress controller

## Usage

### Initial Setup

```bash
# Namespace
kubectl apply -f namespace.yaml

# ConfigMap and Secrets (update values first)
kubectl apply -f configmap.yaml
kubectl apply -f secrets.yaml
```

### Deploy Application

```bash
kubectl apply -f deployment.yaml
kubectl apply -f service.yaml
kubectl apply -f ingress.yaml

# Verify rollout
kubectl get pods -n exposcholar
kubectl logs -f deployment/exposcholar-server -n exposcholar
```

### Full Apply

```bash
kubectl apply -f .
```

## Production Considerations

- Replace placeholder secrets in `secrets.yaml` with Base64-encoded values
- Configure resource requests/limits per environment
- Set ingress hosts/TLS secrets to real domains
- Enable monitoring and logging (Prometheus, Grafana, ELK)
- Configure backups for PostgreSQL/Redis (see `infrastructure/backup`)

## References

- `infrastructure/autoscaling`: HPA/VPA and cluster autoscaler manifests
- `infrastructure/monitoring`: Monitoring stack definitions
- `docs/infrastructure/INFRASTRUCTURE_GUIDE.md`: Full deployment guide

---

Copyright (C) 2025 ExpoScholar contributors.

This documentation is part of the ExpoScholar project, which is licensed
under the GNU General Public License v3.0 or later. See the LICENSE file in
the project root for full details.
