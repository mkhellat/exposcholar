# Infrastructure Overview

This directory centralizes all operational assets required to deploy, operate,
and maintain ExpoScholar in production environments. It provides
infrastructure-as-code definitions, containerization configurations, monitoring
stacks, security hardening, automated backups, and autoscaling policies.

## Purpose

The `infrastructure/` directory serves as the single source of truth for all
operational concerns, enabling:

- **Reproducible deployments**: Docker and Kubernetes manifests ensure
  consistent environments across development, staging, and production.

- **Automated operations**: CronJobs, autoscalers, and monitoring stacks reduce
  manual intervention and improve reliability.

- **Security hardening**: Network policies, RBAC, Pod Security Standards, bot
  blockers, and honeypot configurations protect against common attack vectors.

- **Disaster recovery**: Automated backups with retention policies and restore
  procedures ensure data protection.

- **Infrastructure as Code**: Terraform configurations enable version-controlled
  cloud infrastructure provisioning.

## Directory Structure

| Path            | Purpose                                                         |
|-----------------|-----------------------------------------------------------------|
| `docker/`       | Dockerfiles, docker-compose stacks, Nginx reverse proxy config |
| `kubernetes/`   | Namespace, deployments, services, ingress, secrets, configmaps |
| `autoscaling/` | Horizontal/vertical pod autoscalers, cluster autoscaler        |
| `maintenance/`  | Maintenance page template, whitelist examples, runbooks        |
| `monitoring/`   | Prometheus/Alertmanager/Grafana configs and alert rules        |
| `security/`     | Bot blocker rules, honeypot, network policies, RBAC, Nginx     |
| `backup/`       | CronJobs for PostgreSQL/Redis/app backups and restore scripts  |
| `terraform/`    | AWS infrastructure-as-code (VPC, compute, storage, networking) |

Each subdirectory contains a dedicated README with comprehensive deployment
instructions, operational procedures, and technical details.

## Common Workflows

### Local Development with Docker

1. **Build containers**: From repository root, run `make docker-build` to build
   all Docker images, or `make docker-build-server` / `make docker-build-mobile`
   for individual components.

2. **Start development stack**: Execute `make docker-test` to launch the full
   Docker Compose stack (PostgreSQL, Redis, Django server, Flutter web app,
   Nginx).

3. **Inspect configurations**: Review `docker/Dockerfile` for server build
   process, `docker/Dockerfile.mobile` for Flutter web builds, and
   `docker/nginx.conf` for reverse proxy settings.

4. **Apply security settings**: Bot-blocker and honeypot configurations are
   automatically included via the mounted Nginx config.

5. **View logs**: Use `make docker-test-logs` or `docker-compose logs -f` to
   monitor service output.

6. **Cleanup**: Run `make docker-test-stop` to stop services and
   `make docker-clean` to remove images and volumes.

### Kubernetes Deployment

1. **Prerequisites**: Ensure you have `kubectl` configured with cluster access,
   and that cert-manager and an ingress controller are installed.

2. **Apply core manifests**: Deploy namespace, ConfigMaps, and Secrets from
   `kubernetes/`:
   ```bash
   kubectl apply -f infrastructure/kubernetes/namespace.yaml
   kubectl apply -f infrastructure/kubernetes/configmap.yaml
   kubectl apply -f infrastructure/kubernetes/secrets.yaml
   ```

3. **Deploy application**: Apply deployments, services, and ingress:
   ```bash
   kubectl apply -f infrastructure/kubernetes/deployment.yaml
   kubectl apply -f infrastructure/kubernetes/service.yaml
   kubectl apply -f infrastructure/kubernetes/ingress.yaml
   ```

4. **Enable autoscaling**: Apply Horizontal Pod Autoscaler (HPA), Vertical Pod
   Autoscaler (VPA), and cluster autoscaler:
   ```bash
   kubectl apply -f infrastructure/autoscaling/hpa.yaml
   kubectl apply -f infrastructure/autoscaling/vpa.yaml
   kubectl apply -f infrastructure/autoscaling/cluster-autoscaler.yaml
   ```

5. **Configure secrets**: Replace placeholder values in `secrets.yaml` with
   Base64-encoded production credentials before applying.

6. **Verify deployment**: Check pod status, logs, and service endpoints:
   ```bash
   kubectl get pods -n exposcholar
   kubectl logs -f deployment/exposcholar-server -n exposcholar
   kubectl get ingress -n exposcholar
   ```

### Maintenance Mode Operations

1. **Prepare maintenance assets**: Copy files from `maintenance/` to the
   production maintenance directory:
   ```bash
   sudo mkdir -p /opt/exposcholar/maintenance
   sudo cp infrastructure/maintenance/index.html /opt/exposcholar/maintenance/
   sudo chown www-data:www-data /opt/exposcholar/maintenance -R
   ```

2. **Enable maintenance mode**: Use utility scripts (if available) or manually
   configure Nginx to serve the maintenance page:
   ```bash
   ./scripts/utils/maintenance_mode_enable.sh --reload-nginx
   ```

3. **Configure whitelisting**: Allow specific IPs or geographic regions to
   access the site during maintenance:
   ```bash
   ./scripts/utils/maintenance_mode_whitelist.sh add 192.168.1.100
   ```

4. **Disable maintenance mode**: Restore normal operation after maintenance
   completes:
   ```bash
   ./scripts/utils/maintenance_mode_disable.sh --reload-nginx
   ```

### Monitoring and Alerting Setup

1. **Deploy monitoring stack**: Apply all monitoring resources:
   ```bash
   kubectl apply -f infrastructure/monitoring/k8s-monitoring.yaml
   ```

2. **Verify components**: Ensure Prometheus, Alertmanager, Grafana, node
   exporter, and blackbox exporter are running:
   ```bash
   kubectl get pods -n monitoring
   ```

3. **Access Grafana**: Port-forward the Grafana service and import dashboards:
   ```bash
   kubectl port-forward svc/grafana -n monitoring 3000:3000
   # Open http://localhost:3000 and import dashboards from
   # infrastructure/monitoring/grafana-dashboards/
   ```

4. **Configure alerting**: Update `infrastructure/monitoring/alertmanager.yml`
   with SMTP credentials and Slack webhook URLs, then update the ConfigMap.

5. **Customize alert rules**: Modify
   `infrastructure/monitoring/rules/exposcholar.yml` to adjust alert thresholds
   and add new alert conditions.

### Security Hardening

1. **Apply Pod Security Standards**: Enforce restricted security policy on
   namespaces:
   ```bash
   kubectl apply -f infrastructure/security/pod-security-standards.yaml
   ```

2. **Apply network policies**: Restrict pod-to-pod communication:
   ```bash
   kubectl apply -f infrastructure/security/network-policies.yaml
   ```

3. **Configure RBAC**: Apply role-based access control policies:
   ```bash
   kubectl apply -f infrastructure/security/rbac.yaml
   ```

4. **Deploy bot blocker**: Mount `security/bot-blocker/` directory into Nginx
   containers and include configuration files in `nginx.conf`.

5. **Enable honeypot**: Mount `security/honeypot/honeypot.conf` into Nginx and
   monitor logs for suspicious traffic patterns.

6. **Use hardened Nginx config**: Select appropriate Nginx configuration from
   `security/nginx_exposcholar_config*.conf` variants and mount as
   `/etc/nginx/nginx.conf`.

### Backup and Restore Operations

1. **Deploy backup CronJobs**: Apply automated backup jobs:
   ```bash
   kubectl apply -f infrastructure/backup/backup-cronjob.yaml
   ```

2. **Verify backup execution**: Check CronJob status and recent backup jobs:
   ```bash
   kubectl get cronjob -n exposcholar
   kubectl get jobs -n exposcholar | grep backup
   ```

3. **List backups**: Query S3 bucket to view available backups:
   ```bash
   aws s3 ls s3://exposcholar-backups/postgresql/
   aws s3 ls s3://exposcholar-backups/redis/
   aws s3 ls s3://exposcholar-backups/application/
   ```

4. **Restore from backup**: Use restore scripts for disaster recovery:
   ```bash
   ./infrastructure/backup/restore-scripts/restore-postgresql.sh \
     s3://exposcholar-backups/postgresql/exposcholar-backup-20240115-020000.sql.gz
   ```

5. **Test restore procedures**: Regularly validate backup integrity using the
   disaster recovery test CronJob (runs weekly on Sundays).

### Infrastructure as Code with Terraform

1. **Configure AWS credentials**: Set environment variables or use AWS CLI
   profiles:
   ```bash
   export AWS_ACCESS_KEY_ID=your-access-key
   export AWS_SECRET_ACCESS_KEY=your-secret-key
   export AWS_DEFAULT_REGION=us-west-2
   ```

2. **Initialize Terraform**: Download providers and modules:
   ```bash
   cd infrastructure/terraform
   terraform init
   ```

3. **Review planned changes**: Generate execution plan:
   ```bash
   terraform plan -out=tfplan
   ```

4. **Apply infrastructure**: Provision resources:
   ```bash
   terraform apply tfplan
   ```

5. **Configure remote state** (for shared environments): Set up S3 backend with
   DynamoDB locking to prevent state conflicts:
   ```hcl
   terraform {
     backend "s3" {
       bucket         = "exposcholar-terraform-state"
       key            = "infrastructure/terraform.tfstate"
       region         = "us-west-2"
       dynamodb_table = "terraform-state-lock"
       encrypt        = true
     }
   }
   ```

## Operational Best Practices

### Secrets Management

- **Never commit secrets**: All sensitive data (database passwords, API keys,
  certificates) must be stored in Kubernetes Secrets, not in version control.

- **Use Base64 encoding**: When creating Secrets manually, encode values:
  ```bash
  echo -n "your-password" | base64
  ```

- **Rotate credentials regularly**: Establish a schedule for rotating database
  passwords, API keys, and TLS certificates.

- **Limit secret access**: Use RBAC to restrict which service accounts and users
  can access Secrets.

### Configuration Management

- **Version control all configs**: All configuration files should be tracked in
  Git, with the exception of secrets and environment-specific overrides.

- **Use ConfigMaps for non-sensitive data**: Application settings, feature
  flags, and non-secret environment variables belong in ConfigMaps.

- **Document configuration changes**: Maintain changelogs or commit messages
  that explain why configurations were modified.

### Monitoring and Observability

- **Set up alerting early**: Configure Prometheus alerts and Alertmanager
  routing before deploying to production.

- **Review dashboards regularly**: Use Grafana dashboards to identify trends,
  capacity issues, and performance degradation.

- **Log aggregation**: Consider integrating with centralized logging solutions
  (ELK stack, Loki, CloudWatch) for comprehensive log analysis.

- **Test alerting**: Regularly verify that alerts fire correctly and that
  notification channels (email, Slack) are functional.

### Backup and Disaster Recovery

- **Test restore procedures**: The disaster recovery test CronJob runs weekly,
  but also perform manual restore tests quarterly.

- **Verify backup retention**: Ensure backups older than the retention period
  (30 days for PostgreSQL/application, 7 days for Redis) are automatically
  deleted.

- **Document restore procedures**: Maintain runbooks that detail step-by-step
  restore processes for each component.

- **Off-site storage**: All backups are stored in AWS S3, separate from
  production infrastructure, ensuring protection against regional failures.

### Security Hardening

- **Keep security configs updated**: Regularly update bot blocker lists,
  honeypot rules, and network policies as new threats emerge.

- **Review access controls**: Periodically audit RBAC policies and network
  policies to ensure they follow the principle of least privilege.

- **Monitor security logs**: Review honeypot logs, Nginx access logs, and
  Kubernetes audit logs for suspicious activity.

- **Apply security patches**: Keep base images, Kubernetes versions, and
  dependencies up to date with security patches.

### Autoscaling Configuration

- **Set appropriate thresholds**: HPA CPU/memory thresholds (70% CPU, 80%
  memory) should be tuned based on actual workload patterns.

- **Monitor scaling events**: Review HPA and VPA scaling decisions to ensure
  they align with application requirements.

- **Configure cluster autoscaler**: Ensure cluster autoscaler is properly
  configured for your cloud provider to handle node scaling.

- **Test scaling behavior**: Verify that applications handle pod scaling
  gracefully and that database connections are properly managed.

## Troubleshooting

### Common Issues

**Problem**: Pods fail to start or crash loop.

**Solutions**:
- Check pod logs: `kubectl logs <pod-name> -n exposcholar`
- Verify ConfigMaps and Secrets exist and are correctly mounted
- Review resource requests/limits in deployment manifests
- Check for image pull errors: `kubectl describe pod <pod-name> -n exposcholar`

**Problem**: Services are not accessible.

**Solutions**:
- Verify Service selectors match Deployment labels
- Check Ingress configuration and TLS certificates
- Review network policies that might block traffic
- Test service endpoints directly: `kubectl port-forward svc/<service-name>`

**Problem**: Backups are not running.

**Solutions**:
- Check CronJob status: `kubectl get cronjob -n exposcholar`
- Review recent job executions: `kubectl get jobs -n exposcholar`
- Verify AWS credentials in Secrets
- Check S3 bucket permissions and connectivity

**Problem**: Monitoring stack is not collecting metrics.

**Solutions**:
- Verify Prometheus can scrape targets: Check `/targets` in Prometheus UI
- Review ServiceMonitor or PodMonitor configurations
- Ensure services expose `/metrics` endpoints
- Check RBAC permissions for Prometheus service account

## Additional Resources

- **Kubernetes documentation**: https://kubernetes.io/docs/
- **Prometheus documentation**: https://prometheus.io/docs/
- **Terraform AWS provider**: https://registry.terraform.io/providers/hashicorp/aws/
- **Docker documentation**: https://docs.docker.com/
- **Nginx documentation**: https://nginx.org/en/docs/

## Contributing

When adding new infrastructure components:

1. **Create comprehensive documentation**: Include purpose, usage, configuration
   options, and troubleshooting in the component's README.

2. **Follow naming conventions**: Use consistent naming patterns across all
   manifests and configurations.

3. **Add comments**: Include inline comments in YAML files explaining
   non-obvious configurations.

4. **Test thoroughly**: Validate configurations in development environments
   before applying to production.

5. **Update this README**: Add new components to the directory structure table
   and document common workflows.

## Licensing

Unless otherwise noted, the contents of this directory are distributed under
the GNU General Public License version 3 or (at your option) any later version.
Refer to the root `LICENSE` file for complete licensing terms and conditions.

---

Copyright (C) 2025 ExpoScholar contributors.

This documentation is part of the ExpoScholar project, which is licensed under
the GNU General Public License v3.0 or later. See the LICENSE file in the
project root for full details.
