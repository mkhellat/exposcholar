# Kubernetes Configuration

This directory contains Kubernetes manifests for deploying ExpoScholar on a
Kubernetes cluster. These manifests define the core application components,
networking, and configuration required for a production deployment.

## Overview

The Kubernetes manifests provide a complete deployment configuration for
ExpoScholar, including:

- **Namespace isolation**: All resources are deployed in the `exposcholar`
  namespace for logical separation and easier management.

- **Application deployment**: Django server deployment with configurable
  replicas, resource limits, and health checks.

- **Service discovery**: ClusterIP services expose application endpoints within
  the cluster.

- **External access**: Ingress configuration provides HTTP/HTTPS routing and
  TLS termination for external access.

- **Configuration management**: ConfigMaps store non-sensitive configuration,
  while Secrets (templates provided) store sensitive data.

- **High availability**: Deployment supports multiple replicas with pod
  distribution across nodes.

## File Inventory

- `namespace.yaml`: Defines the `exposcholar` namespace with labels for
  organization and resource management.

- `configmap.yaml`: Application configuration stored as a ConfigMap. Contains
  environment variables, feature flags, and non-sensitive settings. Update
  values before deployment.

- `secrets.yaml`: Secret templates for sensitive data (database passwords, API
  keys, TLS certificates). **Important**: Replace placeholder values with
  Base64-encoded production credentials before applying.

- `deployment.yaml`: Django server deployment configuration. Defines container
  image, resource requests/limits, environment variables, volume mounts, and
  health checks.

- `service.yaml`: ClusterIP service exposing the Django server within the
  cluster. Maps service ports to container ports.

- `ingress.yaml`: Ingress resource for external HTTP/HTTPS access. Configures
  host routing, TLS termination, and path-based routing rules.

## Prerequisites

Before deploying ExpoScholar to Kubernetes, ensure the following are
configured:

1. **Kubernetes cluster**: A functional Kubernetes cluster (version 1.24+) with
   `kubectl` access configured.

2. **Cert-manager**: Installed for automatic TLS certificate management (if
   using TLS). Install via:
   ```bash
   kubectl apply -f https://github.com/cert-manager/cert-manager/releases/download/v1.13.0/cert-manager.yaml
   ```

3. **Ingress controller**: An ingress controller installed (Nginx, Traefik,
   etc.). For Nginx:
   ```bash
   kubectl apply -f https://raw.githubusercontent.com/kubernetes/ingress-nginx/controller-v1.8.1/deploy/static/provider/cloud/deploy.yaml
   ```

4. **Container registry access**: The cluster must be able to pull the
   ExpoScholar container images from your registry.

5. **Persistent storage**: If using persistent volumes for media files,
   ensure a StorageClass is configured.

6. **DNS configuration**: For external access, configure DNS records pointing
   to your ingress controller's external IP or load balancer.

## Deployment Procedure

### Step 1: Create Namespace

```bash
kubectl apply -f infrastructure/kubernetes/namespace.yaml
```

Verify namespace creation:

```bash
kubectl get namespace exposcholar
```

### Step 2: Configure Secrets

**Critical**: Update `secrets.yaml` with production credentials before
applying.

1. **Generate Base64-encoded values**:
   ```bash
   echo -n "your-database-password" | base64
   echo -n "your-secret-key" | base64
   ```

2. **Edit secrets.yaml**: Replace placeholder values with encoded credentials:
   ```yaml
   data:
     postgres-password: <base64-encoded-password>
     django-secret-key: <base64-encoded-secret>
   ```

3. **Apply secrets**:
   ```bash
   kubectl apply -f infrastructure/kubernetes/secrets.yaml
   ```

4. **Verify secrets** (without exposing values):
   ```bash
   kubectl get secrets -n exposcholar
   kubectl describe secret <secret-name> -n exposcholar
   ```

### Step 3: Configure ConfigMap

1. **Edit configmap.yaml**: Update application configuration values:
   ```yaml
   data:
     DEBUG: "False"
     ALLOWED_HOSTS: "yourdomain.com,www.yourdomain.com"
     DATABASE_HOST: "postgresql-service.exposcholar.svc.cluster.local"
   ```

2. **Apply ConfigMap**:
   ```bash
   kubectl apply -f infrastructure/kubernetes/configmap.yaml
   ```

3. **Verify ConfigMap**:
   ```bash
   kubectl get configmap -n exposcholar
   kubectl describe configmap exposcholar-config -n exposcholar
   ```

### Step 4: Deploy Application

1. **Update deployment.yaml**: Set container image, replica count, and
   resource limits:
   ```yaml
   spec:
     replicas: 3  # Adjust based on load requirements
     template:
       spec:
         containers:
         - name: server
           image: your-registry/exposcholar-server:latest
           resources:
             requests:
               cpu: 500m
               memory: 512Mi
             limits:
               cpu: 2000m
               memory: 2Gi
   ```

2. **Apply deployment**:
   ```bash
   kubectl apply -f infrastructure/kubernetes/deployment.yaml
   ```

3. **Verify deployment**:
   ```bash
   kubectl get deployment -n exposcholar
   kubectl get pods -n exposcholar
   kubectl rollout status deployment/exposcholar-server -n exposcholar
   ```

### Step 5: Create Service

```bash
kubectl apply -f infrastructure/kubernetes/service.yaml
```

Verify service:

```bash
kubectl get service -n exposcholar
kubectl describe service exposcholar-server-service -n exposcholar
```

### Step 6: Configure Ingress

1. **Update ingress.yaml**: Set hostnames and TLS configuration:
   ```yaml
   spec:
     rules:
     - host: yourdomain.com
       http:
         paths:
         - path: /
           pathType: Prefix
           backend:
             service:
               name: exposcholar-server-service
               port:
                 number: 8000
     tls:
     - hosts:
       - yourdomain.com
       secretName: exposcholar-tls
   ```

2. **Apply ingress**:
   ```bash
   kubectl apply -f infrastructure/kubernetes/ingress.yaml
   ```

3. **Verify ingress**:
   ```bash
   kubectl get ingress -n exposcholar
   kubectl describe ingress exposcholar-ingress -n exposcholar
   ```

### Step 7: Full Deployment (Alternative)

To apply all manifests at once:

```bash
kubectl apply -f infrastructure/kubernetes/
```

**Note**: Ensure secrets and ConfigMaps are configured before running this
command.

## Configuration Details

### Deployment Configuration

**Replicas**: Default is 2 replicas for high availability. Adjust based on
load requirements:

```yaml
spec:
  replicas: 3  # Increase for higher availability/load
```

**Resource requests and limits**: Configure based on application requirements:

```yaml
resources:
  requests:
    cpu: 500m      # Guaranteed CPU
    memory: 512Mi  # Guaranteed memory
  limits:
    cpu: 2000m     # Maximum CPU
    memory: 2Gi    # Maximum memory
```

**Health checks**: Deployment includes liveness and readiness probes:

```yaml
livenessProbe:
  httpGet:
    path: /health/
    port: 8000
  initialDelaySeconds: 30
  periodSeconds: 10

readinessProbe:
  httpGet:
    path: /health/
    port: 8000
  initialDelaySeconds: 5
  periodSeconds: 5
```

### Service Configuration

**Service type**: ClusterIP (internal cluster access only). For external
access, use Ingress.

**Port mapping**:
- **Port 8000**: HTTP application server
- **Port 9090**: Metrics endpoint (if enabled)

### Ingress Configuration

**TLS termination**: Configured for HTTPS with automatic certificate
management via cert-manager.

**Path routing**: All paths (`/`) route to the Django server service.

**Annotations**: Common annotations for Nginx ingress:
- `nginx.ingress.kubernetes.io/ssl-redirect`: Force HTTPS redirect
- `nginx.ingress.kubernetes.io/proxy-body-size`: Maximum upload size
- `cert-manager.io/cluster-issuer`: Certificate issuer for TLS

## Operational Procedures

### Scaling Deployment

**Manual scaling**:

```bash
kubectl scale deployment exposcholar-server -n exposcholar --replicas=5
```

**Automatic scaling**: See `infrastructure/autoscaling/hpa.yaml` for
Horizontal Pod Autoscaler configuration.

### Rolling Updates

**Update container image**:

```bash
kubectl set image deployment/exposcholar-server \
  server=your-registry/exposcholar-server:v1.2.0 \
  -n exposcholar
```

**Monitor rollout**:

```bash
kubectl rollout status deployment/exposcholar-server -n exposcholar
kubectl get pods -n exposcholar -w
```

**Rollback if needed**:

```bash
kubectl rollout undo deployment/exposcholar-server -n exposcholar
```

### Updating Configuration

**Update ConfigMap**:

1. Edit `configmap.yaml`
2. Apply: `kubectl apply -f infrastructure/kubernetes/configmap.yaml`
3. Restart pods to pick up changes:
   ```bash
   kubectl rollout restart deployment/exposcholar-server -n exposcholar
   ```

**Update Secrets**:

1. Edit `secrets.yaml` with new Base64-encoded values
2. Apply: `kubectl apply -f infrastructure/kubernetes/secrets.yaml`
3. Restart pods:
   ```bash
   kubectl rollout restart deployment/exposcholar-server -n exposcholar
   ```

### Viewing Logs

```bash
# All pods
kubectl logs -f deployment/exposcholar-server -n exposcholar

# Specific pod
kubectl logs -f <pod-name> -n exposcholar

# Previous container instance (if pod restarted)
kubectl logs -f <pod-name> -n exposcholar --previous
```

### Debugging

**Pod status**:

```bash
kubectl get pods -n exposcholar
kubectl describe pod <pod-name> -n exposcholar
```

**Pod events**:

```bash
kubectl get events -n exposcholar --sort-by='.lastTimestamp'
```

**Execute commands in pod**:

```bash
kubectl exec -it <pod-name> -n exposcholar -- /bin/bash
```

**Port forwarding for local access**:

```bash
# Forward service port
kubectl port-forward svc/exposcholar-server-service -n exposcholar 8000:8000

# Forward pod port directly
kubectl port-forward <pod-name> -n exposcholar 8000:8000
```

## Production Considerations

### Security

1. **Secrets management**: Use external secret management systems (HashiCorp
   Vault, AWS Secrets Manager, etc.) instead of storing secrets in YAML files
   for production.

2. **Network policies**: Apply network policies from `infrastructure/security/`
   to restrict pod-to-pod communication.

3. **RBAC**: Configure role-based access control to limit who can modify
   deployments and access secrets.

4. **Pod security**: Use Pod Security Standards to enforce security
   constraints. Apply via:
   ```bash
   kubectl apply -f infrastructure/security/pod-security-standards.yaml
   ```
   Note: Pod Security Policies (PSPs) are deprecated in Kubernetes 1.23+ and
   removed in 1.25+. Pod Security Standards are the modern replacement.

5. **Image security**: Scan container images for vulnerabilities and use
   signed images from trusted registries.

### High Availability

1. **Multiple replicas**: Deploy at least 2-3 replicas for high availability.

2. **Pod distribution**: Use pod anti-affinity to ensure pods are distributed
   across different nodes:
   ```yaml
   affinity:
     podAntiAffinity:
       preferredDuringSchedulingIgnoredDuringExecution:
       - weight: 100
         podAffinityTerm:
           labelSelector:
             matchExpressions:
             - key: app
               operator: In
               values:
               - exposcholar-server
           topologyKey: kubernetes.io/hostname
   ```

3. **Database redundancy**: Use managed database services (RDS, Cloud SQL)
   with multi-AZ deployment for database high availability.

4. **Ingress redundancy**: Deploy multiple ingress controller replicas across
   nodes.

### Performance

1. **Resource limits**: Set appropriate CPU and memory limits based on
   application profiling and load testing.

2. **Horizontal scaling**: Enable HPA (see `infrastructure/autoscaling/`) for
   automatic scaling based on load.

3. **Vertical scaling**: Consider VPA for optimizing resource requests based
   on actual usage.

4. **Caching**: Configure Redis caching (see deployment configuration) to
   reduce database load.

5. **CDN**: Use CloudFront or similar CDN for static asset delivery.

### Monitoring

1. **Metrics**: Expose Prometheus metrics endpoint and configure scraping
   (see `infrastructure/monitoring/`).

2. **Logging**: Integrate with centralized logging (ELK, Loki, CloudWatch)
   for log aggregation and analysis.

3. **Tracing**: Consider distributed tracing (Jaeger, Zipkin) for
   performance analysis.

4. **Alerting**: Configure Prometheus alerts for critical metrics (see
   `infrastructure/monitoring/rules/`).

### Backup and Disaster Recovery

1. **Database backups**: Configure automated backups (see
   `infrastructure/backup/`).

2. **Stateful data**: Ensure persistent volumes for media files are backed
   up regularly.

3. **Configuration backup**: Version control all Kubernetes manifests in
   Git.

4. **Disaster recovery plan**: Document and test restore procedures
   regularly.

## Troubleshooting

### Pods Not Starting

**Symptoms**: Pods remain in `Pending` or `CrashLoopBackOff` state.

**Solutions**:
- Check pod events: `kubectl describe pod <pod-name> -n exposcholar`
- Verify image exists and is accessible: `kubectl describe pod <pod-name> -n exposcholar | grep Image`
- Check resource availability: `kubectl describe nodes`
- Review pod logs: `kubectl logs <pod-name> -n exposcholar`
- Verify ConfigMap and Secrets exist and are correctly mounted

### Service Not Accessible

**Symptoms**: Cannot reach service endpoints.

**Solutions**:
- Verify service selector matches pod labels: `kubectl get pods -n exposcholar --show-labels`
- Check service endpoints: `kubectl get endpoints -n exposcholar`
- Test service from within cluster: `kubectl run -it --rm debug --image=busybox --restart=Never -- wget -O- http://exposcholar-server-service.exposcholar.svc.cluster.local:8000/health/`
- Review network policies that might block traffic

### Ingress Not Working

**Symptoms**: External access fails or returns 404/502 errors.

**Solutions**:
- Verify ingress controller is running: `kubectl get pods -n ingress-nginx`
- Check ingress status: `kubectl describe ingress -n exposcholar`
- Verify DNS points to ingress controller IP: `kubectl get ingress -n exposcholar`
- Review ingress controller logs: `kubectl logs -n ingress-nginx -l app.kubernetes.io/component=controller`
- Check TLS certificate status: `kubectl describe certificate -n exposcholar`

### Configuration Not Applied

**Symptoms**: Pods don't reflect ConfigMap or Secret changes.

**Solutions**:
- Verify ConfigMap/Secret was updated: `kubectl get configmap -n exposcholar -o yaml`
- Restart pods to pick up changes: `kubectl rollout restart deployment/exposcholar-server -n exposcholar`
- Check volume mounts in deployment: `kubectl describe deployment -n exposcholar`
- Verify environment variables are correctly referenced

## Additional Resources

- **Kubernetes Documentation**: https://kubernetes.io/docs/
- **Kubernetes Deployments**: https://kubernetes.io/docs/concepts/workloads/controllers/deployment/
- **Kubernetes Services**: https://kubernetes.io/docs/concepts/services-networking/service/
- **Kubernetes Ingress**: https://kubernetes.io/docs/concepts/services-networking/ingress/
- **Cert-manager**: https://cert-manager.io/docs/
- **Nginx Ingress Controller**: https://kubernetes.github.io/ingress-nginx/

## Licensing

Unless otherwise noted, the contents of this directory are distributed under
the GNU General Public License version 3 or (at your option) any later version.
Refer to the root `LICENSE` file for complete licensing terms and conditions.

---

Copyright (C) 2025 ExpoScholar contributors.

This documentation is part of the ExpoScholar project, which is licensed under
the GNU General Public License v3.0 or later. See the LICENSE file in the
project root for full details.
