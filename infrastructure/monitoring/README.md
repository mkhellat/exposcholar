# Monitoring Stack

This directory contains comprehensive monitoring configurations for ExpoScholar,
including Prometheus for metrics collection, Alertmanager for alert routing,
Grafana for visualization, and supporting exporters for infrastructure and
application monitoring.

## Overview

ExpoScholar implements a complete observability stack that provides:

- **Metrics collection**: Prometheus scrapes metrics from all ExpoScholar
  components, Kubernetes infrastructure, and supporting services.

- **Alerting**: Alertmanager routes alerts based on severity and service,
  sending notifications via email and Slack.

- **Visualization**: Grafana dashboards provide real-time insights into
  application performance, resource utilization, and system health.

- **Infrastructure monitoring**: Node exporter and blackbox exporter provide
  system-level and endpoint health monitoring.

- **Comprehensive coverage**: Monitors Django server, Flutter mobile app,
  PostgreSQL database, Redis cache, and Kubernetes cluster components.

## Architecture

The monitoring stack consists of:

1. **Prometheus**: Time-series database and metrics collection engine
2. **Alertmanager**: Alert routing and notification management
3. **Grafana**: Metrics visualization and dashboard platform
4. **Node Exporter**: System metrics (CPU, memory, disk, network)
5. **Blackbox Exporter**: HTTP/HTTPS endpoint health checks

All components run in the `monitoring` namespace and are configured via
Kubernetes manifests in `k8s-monitoring.yaml`.

## File Inventory

### Configuration Files (Source of Truth)

- `prometheus.yml`: **Source of truth** for Prometheus configuration. Defines
  global settings, scrape intervals, external labels, alerting configuration,
  and all scrape jobs. This file is embedded in the `prometheus-config`
  ConfigMap in `k8s-monitoring.yaml`.

- `alertmanager.yml`: **Source of truth** for Alertmanager configuration.
  Defines routing rules, receivers (email, Slack, webhook), and inhibition
  rules. This file is embedded in the `alertmanager-config` ConfigMap in
  `k8s-monitoring.yaml`.

- `rules/exposcholar.yml`: **Source of truth** for Prometheus alerting rules.
  Defines alert conditions, thresholds, and annotations for all ExpoScholar
  components. This file is embedded in the `prometheus-rules` ConfigMap in
  `k8s-monitoring.yaml`.

### Deployment Manifests

- `k8s-monitoring.yaml`: Complete Kubernetes deployment configuration
  including:
  - Namespace, ServiceAccounts, RBAC (ClusterRole, ClusterRoleBinding)
  - ConfigMaps (embedding content from standalone config files)
  - Deployments for all monitoring components
  - Services exposing monitoring endpoints
  - Resource limits and health checks

### Dashboards

- `grafana-dashboards/exposcholar-overview.json`: Pre-configured Grafana
  dashboard providing overview of ExpoScholar application metrics, including
  request rates, error rates, response times, and resource utilization.

## Configuration Management

### Important: Source of Truth

The standalone configuration files (`prometheus.yml`, `alertmanager.yml`,
`rules/exposcholar.yml`) are the **source of truth**. When editing these
files, you must update the corresponding ConfigMap sections in
`k8s-monitoring.yaml` to keep them synchronized.

### Update Workflow

**Method 1: Update via k8s-monitoring.yaml (Recommended for version control)**

1. Edit the standalone config file (e.g., `prometheus.yml`)
2. Update the corresponding ConfigMap section in `k8s-monitoring.yaml` to match
   the standalone file content
3. Apply the updated manifest:
   ```bash
   kubectl apply -f infrastructure/monitoring/k8s-monitoring.yaml
   kubectl rollout restart deployment/prometheus -n monitoring
   ```

**Method 2: Quick update via kubectl (For rapid testing)**

```bash
# Update Prometheus config
kubectl create configmap prometheus-config \
  --from-file=prometheus.yml \
  -n monitoring \
  --dry-run=client -o yaml | kubectl apply -f -
kubectl rollout restart deployment/prometheus -n monitoring

# Update Alertmanager config
kubectl create configmap alertmanager-config \
  --from-file=alertmanager.yml \
  -n monitoring \
  --dry-run=client -o yaml | kubectl apply -f -
kubectl rollout restart deployment/alertmanager -n monitoring

# Update Prometheus rules
kubectl create configmap prometheus-rules \
  --from-file=rules/exposcholar.yml \
  -n monitoring \
  --dry-run=client -o yaml | kubectl apply -f -
kubectl rollout restart deployment/prometheus -n monitoring
```

**Note**: Method 2 updates the ConfigMap directly but does not update
`k8s-monitoring.yaml`. For consistency, always sync `k8s-monitoring.yaml` after
using Method 2.

## Deployment

### Prerequisites

1. **Kubernetes cluster** with `kubectl` access
2. **Metrics Server** installed (required for Kubernetes metrics)
3. **RBAC enabled** (required for Prometheus service discovery)
4. **Network access** to scrape targets (within cluster)

### Deploy Monitoring Stack

```bash
kubectl apply -f infrastructure/monitoring/k8s-monitoring.yaml
```

This command creates:
- `monitoring` namespace
- ServiceAccounts with appropriate RBAC permissions
- Prometheus, Alertmanager, Grafana deployments and services
- Node exporter and blackbox exporter deployments
- ConfigMaps for Prometheus, Alertmanager, and alert rules

### Verify Deployment

```bash
# Check all pods are running
kubectl get pods -n monitoring

# Verify services
kubectl get svc -n monitoring

# Check Prometheus targets
kubectl port-forward svc/prometheus -n monitoring 9090:9090
# Open http://localhost:9090/targets to verify all targets are up
```

### Access Monitoring Components

**Prometheus**:
```bash
kubectl port-forward svc/prometheus -n monitoring 9090:9090
# Access at http://localhost:9090
```

**Alertmanager**:
```bash
kubectl port-forward svc/alertmanager -n monitoring 9093:9093
# Access at http://localhost:9093
```

**Grafana**:
```bash
kubectl port-forward svc/grafana -n monitoring 3000:3000
# Access at http://localhost:3000
# Default credentials: admin/admin (change on first login)
```

## Prometheus Configuration

### Scrape Jobs

`prometheus.yml` configures the following scrape jobs:

#### Kubernetes Infrastructure

- **Prometheus itself**: Self-monitoring on `localhost:9090`
- **Kubernetes API servers**: Metrics from Kubernetes API server endpoints
- **Kubernetes nodes**: Node-level metrics via Kubernetes API proxy
- **Kubernetes cAdvisor**: Container metrics (CPU, memory, I/O) from nodes
- **Kubernetes service endpoints**: Auto-discovery of services with
  `prometheus.io/scrape=true` annotation

#### ExpoScholar Components

- **exposcholar-server**: Django server metrics from
  `exposcholar-server-service` in `exposcholar` namespace
- **exposcholar-mobile**: Flutter mobile app metrics from
  `exposcholar-mobile-service` in `exposcholar` namespace
- **postgresql**: PostgreSQL metrics from `postgresql-service` in `exposcholar`
  namespace
- **redis**: Redis metrics from `redis-service` in `exposcholar` namespace

#### Supporting Services

- **node-exporter**: System metrics (CPU, memory, disk, network) from node
  exporter endpoints
- **blackbox**: HTTP/HTTPS health checks for ExpoScholar server and mobile
  endpoints

### External Labels

Prometheus adds external labels to all metrics:

- `cluster: 'exposcholar'`: Identifies the cluster
- `environment: 'production'`: Identifies the environment

These labels enable multi-cluster or multi-environment monitoring when using
Prometheus federation or remote write.

### Scrape Intervals

- **Global scrape interval**: 15 seconds
- **Evaluation interval**: 15 seconds (for alert rule evaluation)

Adjust these intervals in `prometheus.yml` based on your requirements:
- **Lower intervals** (5-10s): More granular metrics, higher resource usage
- **Higher intervals** (30-60s): Lower resource usage, less granular metrics

## Alerting Rules

### Alert Groups

`rules/exposcholar.yml` defines alerts organized into groups:

#### ExpoScholar Server Alerts

- **ExpoScholarBackendDown**: Server is down (critical, 1 minute)
- **ExpoScholarBackendHighErrorRate**: High 5xx error rate (warning, 2 minutes)
- **ExpoScholarBackendHighResponseTime**: 95th percentile response time > 2s
  (warning, 5 minutes)
- **ExpoScholarBackendHighMemoryUsage**: Memory usage > 80% of limit (warning,
  5 minutes)
- **ExpoScholarBackendHighCPUUsage**: CPU usage > 80% (warning, 5 minutes)

#### ExpoScholar Mobile Alerts

- **ExpoScholarFrontendDown**: Mobile app is down (critical, 1 minute)
- **ExpoScholarFrontendHighErrorRate**: High 5xx error rate (warning, 2 minutes)
- **ExpoScholarFrontendHighResponseTime**: 95th percentile response time > 1s
  (warning, 5 minutes)

#### Database Alerts

- **PostgreSQLDown**: PostgreSQL is down (critical, 1 minute)
- **PostgreSQLHighConnections**: Active connections > 80 (warning, 5 minutes)
- **PostgreSQLHighDiskUsage**: Database size > 10GB (warning, 5 minutes)
- **RedisDown**: Redis is down (critical, 1 minute)
- **RedisHighMemoryUsage**: Memory usage > 80% of limit (warning, 5 minutes)

#### Kubernetes Infrastructure Alerts

- **KubernetesNodeDown**: Node is down (critical, 1 minute)
- **KubernetesPodCrashLooping**: Pod is crash looping (warning, 5 minutes)
- **KubernetesPodNotReady**: Pod is not ready (warning, 5 minutes)
- **KubernetesHighCPUUsage**: Node CPU usage > 80% (warning, 5 minutes)
- **KubernetesHighMemoryUsage**: Node memory usage > 80% (warning, 5 minutes)

#### Infrastructure Alerts

- **HighDiskUsage**: Disk usage > 90% (critical, 5 minutes)
- **HighNetworkLatency**: 95th percentile latency > 5s (warning, 5 minutes)
- **CertificateExpiringSoon**: SSL certificate expires in < 30 days (warning,
  1 hour)

### Customizing Alert Thresholds

Edit `rules/exposcholar.yml` to adjust alert thresholds:

```yaml
- alert: ExpoScholarBackendHighErrorRate
  expr: rate(http_requests_total{job="exposcholar-server",status=~"5.."}[5m]) > 0.05
  # Changed from 0.1 to 0.05 for more sensitive alerting
```

After editing, update the ConfigMap in `k8s-monitoring.yaml` and apply.

## Alertmanager Configuration

### Routing

Alertmanager routes alerts based on labels:

- **Critical alerts**: Routed to `critical-alerts` receiver (email to admin,
  Slack to #alerts-critical)
- **Warning alerts**: Routed to `warning-alerts` receiver (email to devops,
  Slack to #alerts-warning)
- **Server-specific alerts**: Routed to `server-alerts` receiver (email to
  server team, Slack to #server-alerts)
- **Mobile-specific alerts**: Routed to `mobile-alerts` receiver (email to
  mobile team, Slack to #mobile-alerts)
- **Default**: All other alerts go to `web.hook` receiver

### Receivers

Configured receivers:

1. **web.hook**: Generic webhook receiver (default)
2. **critical-alerts**: Email + Slack for critical issues
3. **warning-alerts**: Email + Slack for warnings
4. **server-alerts**: Email + Slack for server-specific issues
5. **mobile-alerts**: Email + Slack for mobile-specific issues

### Notification Channels

**Email configuration**:
- SMTP server: `localhost:587` (update in `alertmanager.yml`)
- SMTP authentication: Configured via `smtp_auth_username` and
  `smtp_auth_password`
- From address: `alerts@exposcholar.com`

**Slack configuration**:
- Webhook URL: Set `YOUR_SLACK_WEBHOOK_URL` in `alertmanager.yml`
- Channels: Configured per receiver (#alerts-critical, #alerts-warning, etc.)

### Inhibition Rules

Alertmanager suppresses warning alerts when critical alerts are firing for the
same service/instance:

```yaml
inhibit_rules:
  - source_match:
      severity: 'critical'
    target_match:
      severity: 'warning'
    equal: ['alertname', 'dev', 'instance']
```

## Grafana Dashboards

### Importing Dashboards

1. **Port-forward Grafana**:
   ```bash
   kubectl port-forward svc/grafana -n monitoring 3000:3000
   ```

2. **Login**: Default credentials are `admin/admin` (change on first login)

3. **Import dashboard**:
   - Navigate to Dashboards → Import
   - Upload `grafana-dashboards/exposcholar-overview.json`
   - Select Prometheus as data source
   - Click Import

### Dashboard Features

The ExpoScholar overview dashboard includes:

- **Request metrics**: Total requests, requests per second, error rates
- **Response times**: P50, P95, P99 latency percentiles
- **Resource utilization**: CPU, memory usage for server and mobile
- **Database metrics**: Connection counts, query performance, disk usage
- **Redis metrics**: Memory usage, hit rates, command statistics
- **Kubernetes metrics**: Pod status, node utilization, cluster health

### Creating Custom Dashboards

1. Access Grafana UI
2. Create new dashboard
3. Add panels with Prometheus queries
4. Export dashboard JSON
5. Save to `grafana-dashboards/` for version control

## Operational Procedures

### Reloading Prometheus Configuration

Prometheus supports configuration reload via API (when `--web.enable-lifecycle`
is enabled):

```bash
# Reload configuration
curl -X POST http://localhost:9090/-/reload

# Or via kubectl
kubectl exec -n monitoring deployment/prometheus -- \
  wget -qO- --post-data="" http://localhost:9090/-/reload
```

**Note**: Configuration changes that require a full restart (e.g., storage
settings) still require pod restart.

### Testing Alerts

```bash
# Trigger test alert
kubectl exec -n monitoring deployment/prometheus -- \
  wget -qO- "http://localhost:9090/api/v1/query?query=vector(1)"

# Check Alertmanager for received alerts
kubectl port-forward svc/alertmanager -n monitoring 9093:9093
# Open http://localhost:9093 to view alerts
```

### Viewing Metrics

**PromQL queries** (in Prometheus UI):

```promql
# Request rate
rate(http_requests_total{job="exposcholar-server"}[5m])

# Error rate
rate(http_requests_total{job="exposcholar-server",status=~"5.."}[5m])

# Response time (95th percentile)
histogram_quantile(0.95, rate(http_request_duration_seconds_bucket{job="exposcholar-server"}[5m]))

# Memory usage
container_memory_usage_bytes{job="exposcholar-server"} / container_spec_memory_limit_bytes{job="exposcholar-server"}
```

### Backup and Restore

**Backup Prometheus data**:

```bash
# Prometheus data is stored in emptyDir volume (ephemeral)
# For persistent storage, configure PersistentVolume in deployment
# Backup current data:
kubectl exec -n monitoring deployment/prometheus -- \
  tar czf - /prometheus/ | gzip > prometheus-backup-$(date +%Y%m%d).tar.gz
```

**Restore Prometheus data**:

```bash
# Extract and copy to pod
gunzip prometheus-backup-YYYYMMDD.tar.gz
kubectl cp prometheus-backup-YYYYMMDD.tar \
  monitoring/prometheus-pod:/prometheus/restore.tar
kubectl exec -n monitoring deployment/prometheus -- \
  tar xzf /prometheus/restore.tar -C /prometheus/
```

## Troubleshooting

### Prometheus Not Scraping Targets

**Symptoms**: Targets show as "DOWN" in Prometheus UI.

**Solutions**:
- Verify targets are accessible: `kubectl get endpoints -n exposcholar`
- Check service annotations: Services must have
  `prometheus.io/scrape: "true"` annotation
- Review Prometheus logs: `kubectl logs -n monitoring deployment/prometheus`
- Verify RBAC permissions: Check ClusterRole and ClusterRoleBinding
- Test connectivity: `kubectl exec -n monitoring deployment/prometheus -- wget -O- http://exposcholar-server-service.exposcholar.svc.cluster.local:8000/metrics`

### Alerts Not Firing

**Symptoms**: Conditions are met but alerts don't appear.

**Solutions**:
- Verify alert rules are loaded: Check `/rules` in Prometheus UI
- Review rule syntax: `promtool check rules rules/exposcholar.yml`
- Check evaluation interval: Ensure Prometheus evaluates rules frequently
  enough
- Verify metric names: Ensure alert expressions match actual metric names
- Check Alertmanager connectivity: Verify Prometheus can reach Alertmanager

### Alertmanager Not Sending Notifications

**Symptoms**: Alerts appear in Alertmanager but no emails/Slack messages.

**Solutions**:
- Verify SMTP configuration: Test SMTP connection
- Check Slack webhook URL: Ensure webhook is valid and not expired
- Review Alertmanager logs: `kubectl logs -n monitoring deployment/alertmanager`
- Test receivers: Use Alertmanager UI to test notification channels
- Verify routing rules: Check alert labels match route matchers

### Grafana Cannot Query Prometheus

**Symptoms**: Grafana shows "Data source error" or no data.

**Solutions**:
- Verify Prometheus data source URL in Grafana settings
- Check network connectivity: Grafana must be able to reach Prometheus service
- Verify Prometheus is running: `kubectl get pods -n monitoring`
- Test Prometheus API: `curl http://prometheus.monitoring.svc.cluster.local:9090/api/v1/query?query=up`
- Review Grafana logs: `kubectl logs -n monitoring deployment/grafana`

### High Resource Usage

**Symptoms**: Monitoring stack consumes excessive CPU/memory.

**Solutions**:
- Reduce scrape interval: Increase `scrape_interval` in `prometheus.yml`
- Limit metrics retention: Adjust `--storage.tsdb.retention.time` in deployment
- Reduce number of targets: Remove unnecessary scrape jobs
- Increase resource limits: Adjust CPU/memory limits in deployment
- Use recording rules: Pre-compute expensive queries to reduce load

## Best Practices

### Metrics Collection

1. **Label cardinality**: Avoid high-cardinality labels (e.g., user IDs) that
   cause metric explosion

2. **Recording rules**: Use recording rules for frequently queried expressions
   to improve performance

3. **Metric naming**: Follow Prometheus naming conventions
   (`snake_case`, units in suffix)

4. **Scrape intervals**: Balance granularity with resource usage (15-30s is
   typical)

### Alerting

1. **Alert fatigue**: Avoid too many alerts; focus on actionable conditions

2. **Alert grouping**: Use Alertmanager grouping to reduce notification spam

3. **Runbooks**: Document alert response procedures for each alert

4. **Testing**: Regularly test alerting to ensure notifications work

5. **Threshold tuning**: Adjust thresholds based on actual behavior, not
   arbitrary values

### Dashboard Design

1. **Key metrics first**: Place most important metrics at the top

2. **Consistent units**: Use consistent time ranges and units across panels

3. **Color coding**: Use consistent colors (red=critical, yellow=warning,
   green=ok)

4. **Annotations**: Add annotations for deployments and incidents

5. **Refresh intervals**: Set appropriate auto-refresh intervals (30s-5m)

## Additional Resources

- **Prometheus Documentation**: https://prometheus.io/docs/
- **PromQL Guide**: https://prometheus.io/docs/prometheus/latest/querying/basics/
- **Alertmanager Documentation**: https://prometheus.io/docs/alerting/latest/alertmanager/
- **Grafana Documentation**: https://grafana.com/docs/
- **Kubernetes Monitoring**: https://kubernetes.io/docs/tasks/debug/debug-cluster/resource-metrics-pipeline/
- **Prometheus Best Practices**: https://prometheus.io/docs/practices/

## Licensing

Unless otherwise noted, the contents of this directory are distributed under
the GNU General Public License version 3 or (at your option) any later version.
Refer to the root `LICENSE` file for complete licensing terms and conditions.

---

Copyright (C) 2025 ExpoScholar contributors.

This documentation is part of the ExpoScholar project, which is licensed under
the GNU General Public License v3.0 or later. See the LICENSE file in the
project root for full details.
