# Autoscaling Configuration

This directory contains Kubernetes autoscaling configurations for ExpoScholar,
including Horizontal Pod Autoscalers (HPA), Vertical Pod Autoscalers (VPA),
and cluster autoscaler deployment. These configurations enable automatic
scaling of application pods and cluster nodes based on resource utilization
and demand.

## Overview

ExpoScholar implements a multi-level autoscaling strategy:

- **Horizontal Pod Autoscaling (HPA)**: Automatically scales the number of pod
  replicas based on CPU, memory, and custom metrics (e.g., HTTP requests per
  second).

- **Vertical Pod Autoscaling (VPA)**: Automatically adjusts CPU and memory
  requests and limits for pods based on historical usage patterns.

- **Cluster Autoscaler**: Automatically adds or removes nodes from the
  Kubernetes cluster based on pod scheduling requirements and resource
  availability.

This combination ensures optimal resource utilization, cost efficiency, and
application performance under varying load conditions.

## File Inventory

- `hpa.yaml`: Horizontal Pod Autoscaler definitions for ExpoScholar server
  and mobile components. Configures scaling based on CPU, memory, and HTTP
  request metrics.

- `vpa.yaml`: Vertical Pod Autoscaler definitions for ExpoScholar server and
  mobile components. Automatically adjusts resource requests and limits.

- `cluster-autoscaler.yaml`: Cluster autoscaler deployment configuration for
  automatically scaling cluster nodes. Includes ServiceAccount, ClusterRole,
  ClusterRoleBinding, and Deployment.

## Horizontal Pod Autoscaling (HPA)

### ExpoScholar Server HPA

**Target**: `exposcholar-server` deployment

**Scaling metrics**:
- **CPU utilization**: Target 70% average utilization
- **Memory utilization**: Target 80% average utilization
- **HTTP requests per second**: Custom metric (if available)

**Scaling range**: 2 to 10 replicas

**Behavior**:
- **Scale up**: When average CPU > 70%, memory > 80%, or request rate exceeds
  threshold, HPA increases replica count
- **Scale down**: When metrics are below thresholds, HPA decreases replica
  count after stabilization period

**Configuration**:
```yaml
minReplicas: 2
maxReplicas: 10
metrics:
  - type: Resource
    resource:
      name: cpu
      target:
        type: Utilization
        averageUtilization: 70
  - type: Resource
    resource:
      name: memory
      target:
        type: Utilization
        averageUtilization: 80
```

### ExpoScholar Mobile HPA

**Target**: `exposcholar-mobile` deployment

**Scaling metrics**:
- **CPU utilization**: Target 70% average utilization
- **Memory utilization**: Target 80% average utilization

**Scaling range**: 1 to 5 replicas

**Behavior**: Similar to server HPA but with lower maximum replicas due to
typically lower load on mobile/web frontend.

## Vertical Pod Autoscaling (VPA)

### ExpoScholar Server VPA

**Target**: `exposcholar-server` deployment

**Update mode**: `Auto` (automatically applies recommended resource values)

**Resource constraints**:
- **Minimum allowed**: 100m CPU, 128Mi memory
- **Maximum allowed**: 2 CPU, 4Gi memory
- **Controlled resources**: CPU and memory (both requests and limits)

**Behavior**:
- VPA analyzes historical pod resource usage
- Recommends optimal CPU and memory requests/limits
- Automatically updates pod specifications (in Auto mode)
- Pods are evicted and recreated with new resource values

### ExpoScholar Mobile VPA

**Target**: `exposcholar-mobile` deployment

**Update mode**: `Auto`

**Resource constraints**:
- **Minimum allowed**: 50m CPU, 64Mi memory
- **Maximum allowed**: 1 CPU, 2Gi memory
- **Controlled resources**: CPU and memory (both requests and limits)

## Cluster Autoscaler

### Overview

The cluster autoscaler automatically adjusts the number of nodes in the
Kubernetes cluster based on:

- **Unschedulable pods**: Adds nodes when pods cannot be scheduled due to
  insufficient resources

- **Underutilized nodes**: Removes nodes when they are underutilized and their
  pods can be rescheduled elsewhere

### Configuration

**Deployment**: `cluster-autoscaler` in `kube-system` namespace

**Service Account**: `cluster-autoscaler` with ClusterRole permissions

**Required permissions**:
- Create/patch events and endpoints
- Create pod evictions
- Update pod status
- Get/update cluster autoscaler endpoints
- List/watch nodes, pods, namespaces, persistent volumes
- Get/list/watch configmaps

**Cloud provider integration**: Configured for AWS (EKS) with auto-discovery
of node groups.

**Scaling behavior**:
- **Scale up**: When pods are pending due to insufficient resources, adds nodes
  (respects node group min/max limits)
- **Scale down**: Removes nodes that are underutilized for 10+ minutes and
  whose pods can be rescheduled

## Deployment

### Prerequisites

1. **Kubernetes cluster** with Metrics Server installed (required for HPA)
2. **VPA components** installed (if using VPA):
   - VPA Recommender
   - VPA Updater
   - VPA Admission Controller
3. **Cluster autoscaler** compatible cloud provider (AWS EKS, GKE, AKS, etc.)
4. **Appropriate RBAC permissions** for creating autoscaler resources

### Deploy HPA

```bash
kubectl apply -f infrastructure/autoscaling/hpa.yaml
```

Verify HPA status:

```bash
kubectl get hpa -n exposcholar
kubectl describe hpa exposcholar-server-hpa -n exposcholar
```

### Deploy VPA

**Note**: VPA requires the VPA components to be installed in your cluster. If
not installed, HPA will work independently.

```bash
kubectl apply -f infrastructure/autoscaling/vpa.yaml
```

Verify VPA status:

```bash
kubectl get vpa -n exposcholar
kubectl describe vpa exposcholar-server-vpa -n exposcholar
```

### Deploy Cluster Autoscaler

```bash
kubectl apply -f infrastructure/autoscaling/cluster-autoscaler.yaml
```

Verify cluster autoscaler:

```bash
kubectl get deployment cluster-autoscaler -n kube-system
kubectl logs deployment/cluster-autoscaler -n kube-system
```

## Monitoring and Observability

### HPA Metrics

View current HPA status and scaling decisions:

```bash
# Get HPA status
kubectl get hpa -n exposcholar

# Detailed HPA information
kubectl describe hpa exposcholar-server-hpa -n exposcholar
```

HPA status includes:
- Current replica count
- Desired replica count
- Current metrics values vs. targets
- Last scaling event timestamp

### VPA Recommendations

View VPA recommendations:

```bash
# Get VPA status
kubectl get vpa -n exposcholar

# View recommendations
kubectl describe vpa exposcholar-server-vpa -n exposcholar
```

VPA status includes:
- Recommended CPU requests/limits
- Recommended memory requests/limits
- Current pod resource usage
- Recommendation confidence

### Cluster Autoscaler Logs

Monitor cluster autoscaler activity:

```bash
# View logs
kubectl logs deployment/cluster-autoscaler -n kube-system -f

# Check for scaling events
kubectl logs deployment/cluster-autoscaler -n kube-system | grep -i scale
```

## Configuration Tuning

### Adjust HPA Thresholds

Edit `hpa.yaml` to modify scaling thresholds:

```yaml
metrics:
  - type: Resource
    resource:
      name: cpu
      target:
        type: Utilization
        averageUtilization: 60  # Lower threshold = more aggressive scaling
```

**Considerations**:
- **Lower thresholds** (e.g., 50-60%): More aggressive scaling, higher cost,
  better performance under load
- **Higher thresholds** (e.g., 80-90%): Less aggressive scaling, lower cost,
  may experience performance degradation under sudden load

### Adjust Scaling Range

Modify `minReplicas` and `maxReplicas`:

```yaml
minReplicas: 3  # Higher minimum = better availability, higher cost
maxReplicas: 20  # Higher maximum = handles larger traffic spikes
```

**Considerations**:
- **Minimum replicas**: Ensures high availability and load distribution
- **Maximum replicas**: Limits cost and prevents runaway scaling

### Configure VPA Constraints

Adjust resource limits in `vpa.yaml`:

```yaml
resourcePolicy:
  containerPolicies:
  - containerName: server
    minAllowed:
      cpu: 200m      # Increase minimum for performance-critical apps
      memory: 256Mi
    maxAllowed:
      cpu: 4         # Increase maximum for high-traffic scenarios
      memory: 8Gi
```

### VPA Update Modes

VPA supports three update modes:

- **Auto**: Automatically applies recommendations (requires VPA Updater)
- **Recreate**: Applies recommendations by recreating pods
- **Off**: Only provides recommendations, does not apply changes

For production, consider using `Recreate` or `Off` mode to have more control
over when resource changes are applied.

## Best Practices

### HPA Configuration

1. **Set appropriate thresholds**: Base thresholds on actual workload
   characteristics. Monitor metrics over time to identify optimal values.

2. **Use multiple metrics**: Combine CPU, memory, and custom metrics (e.g.,
   request rate) for more accurate scaling decisions.

3. **Configure scaling behavior**: Use `behavior` field to control scaling
   speed and stabilization periods:
   ```yaml
   behavior:
     scaleDown:
       stabilizationWindowSeconds: 300  # Wait 5 min before scaling down
       policies:
       - type: Percent
         value: 50
         periodSeconds: 60
   ```

4. **Monitor scaling events**: Review HPA events regularly to ensure scaling
   behavior matches expectations.

### VPA Configuration

1. **Start with Off mode**: Use `Off` mode initially to review recommendations
   before enabling automatic updates.

2. **Set realistic constraints**: Configure min/max limits based on application
   requirements and cluster capacity.

3. **Monitor recommendations**: Regularly review VPA recommendations to
   understand resource usage patterns.

4. **Coordinate with HPA**: VPA adjusts resource requests, which affects HPA
   scaling decisions. Ensure both are configured appropriately.

### Cluster Autoscaler

1. **Configure node group limits**: Set appropriate min/max node counts in your
   cloud provider to prevent excessive scaling.

2. **Use node labels/taints**: Configure node affinity and tolerations to
   control which pods can be scheduled on autoscaled nodes.

3. **Monitor scaling events**: Review cluster autoscaler logs to understand
   scaling decisions and optimize configuration.

4. **Set scaling delays**: Configure appropriate delays to prevent rapid
   scale-up/scale-down cycles.

## Troubleshooting

### HPA Not Scaling

**Symptoms**: HPA exists but replica count doesn't change.

**Solutions**:
- Verify Metrics Server is installed and running
- Check HPA status: `kubectl describe hpa <name> -n exposcholar`
- Verify metrics are available: `kubectl top pods -n exposcholar`
- Check for scaling constraints (min/max replicas already reached)
- Review HPA events: `kubectl get events -n exposcholar --field-selector involvedObject.name=<hpa-name>`

### VPA Not Updating Pods

**Symptoms**: VPA provides recommendations but pods aren't updated.

**Solutions**:
- Verify VPA Updater is installed and running
- Check VPA update mode (must be `Auto` or `Recreate` for automatic updates)
- Review VPA status: `kubectl describe vpa <name> -n exposcholar`
- Check VPA Updater logs: `kubectl logs -n kube-system -l app=vpa-updater`
- Verify pod disruption budgets aren't preventing updates

### Cluster Autoscaler Not Adding Nodes

**Symptoms**: Pods are pending but no new nodes are created.

**Solutions**:
- Verify cluster autoscaler is running: `kubectl get deployment -n kube-system cluster-autoscaler`
- Check cluster autoscaler logs for errors
- Verify node group configuration in cloud provider
- Check node group min/max limits haven't been reached
- Verify IAM permissions for cluster autoscaler to manage node groups
- Review pending pods: `kubectl get pods --all-namespaces --field-selector status.phase=Pending`

### Excessive Scaling

**Symptoms**: Too many pods or nodes are created, leading to high costs.

**Solutions**:
- Review and adjust HPA thresholds (increase CPU/memory targets)
- Reduce maximum replica counts in HPA
- Configure scaling behavior to slow down scale-up
- Review cluster autoscaler node group maximum limits
- Check for metric anomalies causing false scaling triggers

## Additional Resources

- **Kubernetes HPA**: https://kubernetes.io/docs/tasks/run-application/horizontal-pod-autoscale/
- **Kubernetes VPA**: https://github.com/kubernetes/autoscaler/tree/master/vertical-pod-autoscaler
- **Cluster Autoscaler**: https://github.com/kubernetes/autoscaler/tree/master/cluster-autoscaler
- **Metrics Server**: https://github.com/kubernetes-sigs/metrics-server
- **Custom Metrics**: https://kubernetes.io/docs/tasks/run-application/horizontal-pod-autoscale-walkthrough/#autoscaling-on-multiple-metrics-and-custom-metrics

## Licensing

Unless otherwise noted, the contents of this directory are distributed under
the GNU General Public License version 3 or (at your option) any later version.
Refer to the root `LICENSE` file for complete licensing terms and conditions.

---

Copyright (C) 2025 ExpoScholar contributors.

This documentation is part of the ExpoScholar project, which is licensed under
the GNU General Public License v3.0 or later. See the LICENSE file in the
project root for full details.

