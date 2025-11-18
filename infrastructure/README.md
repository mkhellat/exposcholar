# Infrastructure Overview

This directory centralizes every operational asset required to run
ExpoScholar. It covers local container builds, Kubernetes manifests,
autoscaling policies, monitoring stacks, security hardening, backups,
and Terraform-based infrastructure provisioning.

## Subdirectories

| Path            | Purpose                                                         |
|-----------------|-----------------------------------------------------------------|
| `docker/`       | Dockerfiles, docker-compose stacks, Nginx reverse proxy config |
| `kubernetes/`   | Namespace, deployments, services, ingress, secrets, configmaps |
| `autoscaling/`  | Horizontal/vertical pod autoscalers, cluster autoscaler        |
| `maintenance/`  | Maintenance page template, whitelist examples, runbooks        |
| `monitoring/`   | Prometheus/Alertmanager/Grafana configs and alert rules        |
| `security/`     | Bot blocker rules, honeypot, network policies, RBAC, Nginx     |
| `backup/`       | CronJobs for PostgreSQL/Redis/app backups and restore scripts  |
| `terraform/`    | AWS infrastructure-as-code (VPC, compute, storage, networking) |

Each directory contains a dedicated README with deployment instructions
and operational notes.

## Common Workflows

### Local Development
1. From the repository root, run `make docker-build` / `make docker-test`
2. Inspect `docker/` for Dockerfiles, compose stacks, and `nginx.conf`
3. Apply maintenance/bot-blocker settings via the mounted Nginx config

### Kubernetes Deployment
1. Apply core manifests from `kubernetes/`
2. Enable autoscaling via `autoscaling/hpa.yaml`, `autoscaling/vpa.yaml`,
   and `autoscaling/cluster-autoscaler.yaml`
3. Configure secrets/configmaps before rolling out deployments

### Maintenance Mode
1. Copy assets from `maintenance/` to `/opt/exposcholar/maintenance/`
2. Enable/disable via scripts under `scripts/utils/`
3. Manage whitelist files (`whitelist.conf.example`, `whitelist_geo.conf.example`)

### Monitoring and Alerting
1. Deploy resources from `monitoring/` (Prometheus, Alertmanager, Grafana)
2. Load dashboards under `monitoring/grafana-dashboards/`
3. Customize alerting via `monitoring/rules/` and `alertmanager.yml`

### Security Hardening
1. Include bot-blocker and honeypot configs from `security/`
2. Apply Kubernetes network policies, RBAC, and pod security policies
3. Use `nginx_exposcholar_config*.conf` for production-grade Nginx servers

### Backup and Restore
1. Install CronJobs defined in `backup/backup-cronjob.yaml`
2. Use `restore-scripts/restore-postgresql.sh` and
   `restore-scripts/restore-redis.sh` for disaster recovery
3. Review S3 retention policies embedded in the CronJobs

### Infrastructure as Code
1. Configure AWS credentials
2. Run `terraform init/plan/apply` in `terraform/`
3. Manage VPCs, subnets, EC2, RDS, ALB, S3, CloudFront via Terraform modules

## Operational Notes

- Ensure secrets referenced by Kubernetes manifests (DB, Redis, AWS) exist
- Keep bot-blocker lists and honeypot configs up to date
- Regularly test backup/restore procedures (CronJob included)
- Before applying Terraform in shared environments, set up remote state
  (S3 + DynamoDB) to prevent state conflicts

## Licensing

Unless otherwise noted, the contents of this directory are distributed under
the GNU General Public License version 3 or (at your option) any later version.
Refer to the root `LICENSE` file for complete licensing terms and conditions.

