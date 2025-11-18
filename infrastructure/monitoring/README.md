# Monitoring Stack

This directory contains Prometheus, Alertmanager, Grafana, and supporting
monitoring assets for ExpoScholar.

## File Inventory

- `prometheus.yml`: Prometheus configuration (global settings, scrape jobs)
- `alertmanager.yml`: Alertmanager routing and receivers
- `k8s-monitoring.yaml`: Kubernetes manifests (namespace, RBAC, deployments,
  services, ConfigMaps)
- `rules/`: Prometheus alerting rules (`exposcholar.yml`)
- `grafana-dashboards/`: JSON dashboards for Grafana

## Usage

### Deploy Monitoring Stack

```bash
kubectl apply -f infrastructure/monitoring/k8s-monitoring.yaml
```

This command creates:
- `monitoring` namespace
- Prometheus, Alertmanager, Grafana deployments/services
- Node exporter and blackbox exporter deployments
- ConfigMaps for Prometheus, Alertmanager, and alert rules

### Update Configurations

```bash
# Update Prometheus config
kubectl create configmap prometheus-config \
  --from-file=prometheus.yml \
  --dry-run=client -o yaml | kubectl apply -f -
kubectl rollout restart deployment/prometheus -n monitoring

# Update Alertmanager config
kubectl create configmap alertmanager-config \
  --from-file=alertmanager.yml \
  --dry-run=client -o yaml | kubectl apply -f -
kubectl rollout restart deployment/alertmanager -n monitoring
```

### Grafana Dashboards

1. Port-forward Grafana:
   ```bash
   kubectl port-forward svc/grafana -n monitoring 3000:3000
   ```
2. Login (default admin/admin or configured secret).
3. Import JSON dashboards from `grafana-dashboards/`.

## Prometheus Jobs

`prometheus.yml` scrapes:
- Kubernetes API servers, nodes, cAdvisor, service endpoints
- ExpoScholar server/mobile/DB/Redis services
- Node exporter
- Blackbox exporter (HTTP probes)

## Alerting

`rules/exposcholar.yml` defines alerts for:
- Backend and frontend availability, latency, error rates
- PostgreSQL and Redis health (connections, memory)
- Kubernetes node/pod status
- Infrastructure metrics (disk usage, certificate expiry)

Alertmanager routes alerts by severity/service to email and Slack receivers.

## Security

- Store SMTP/Slack credentials as Kubernetes secrets.
- Restrict access to the `monitoring` namespace via RBAC.
- Use ingress with authentication if exposing Grafana externally.

---

Copyright (C) 2025 ExpoScholar contributors.

This documentation is part of the ExpoScholar project, which is licensed
under the GNU General Public License v3.0 or later. See the LICENSE file in
the project root for full details.

