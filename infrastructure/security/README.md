# Security Configuration

This directory contains comprehensive security configurations for ExpoScholar,
including bot blocking rules, honeypot endpoints, Kubernetes network policies,
RBAC definitions, pod security policies, and hardened Nginx configurations.
These configurations protect against common attack vectors and enforce
defense-in-depth principles.

## Overview

ExpoScholar implements a multi-layered security approach:

- **Network isolation**: Kubernetes network policies restrict pod-to-pod
  communication to only necessary connections.

- **Access control**: RBAC policies enforce least-privilege access for
  service accounts and users.

- **Traffic filtering**: Bot blocker rules identify and block malicious bots,
  scrapers, and automated attacks.

- **Threat detection**: Honeypot endpoints log and monitor suspicious traffic
  patterns.

- **Web server hardening**: Production-grade Nginx configurations with security
  headers, rate limiting, and optimized settings.

- **Pod security**: Pod security policies enforce security constraints on
  container execution.

## File Inventory

### Bot Blocker Configuration

- `bot-blocker/blacklist.conf`: IP addresses and ranges known for malicious
  activity. Blocks known attackers, botnets, and compromised hosts.

- `bot-blocker/bots.conf`: User agent patterns for known malicious bots and
  scrapers. Blocks automated tools that don't identify themselves properly.

- `bot-blocker/referrers.conf`: Referrer patterns for spam and malicious
  traffic sources. Blocks traffic from known spam referrers.

- `bot-blocker/scanners.conf`: Patterns for vulnerability scanners and
  penetration testing tools. Blocks automated security scanners.

- `bot-blocker/whitelist.conf`: IP addresses and patterns that should always
  be allowed, overriding other bot blocker rules. Use for legitimate services
  and known-good IPs.

### Honeypot Configuration

- `honeypot/honeypot.conf`: Nginx configuration defining fake endpoints that
  appear legitimate but are designed to attract malicious traffic. All
  requests to these endpoints are logged for analysis.

### Kubernetes Security Policies

- `network-policies.yaml`: Kubernetes NetworkPolicy resources that restrict
  ingress and egress traffic for all ExpoScholar components. Enforces
  micro-segmentation and limits attack surface.

- `pod-security-standards.yaml`: Pod Security Standards configuration using
  namespace labels. Enforces restricted security policy for maximum security.
- `pod-security-policies.yaml`: Legacy Pod Security Policy definitions
  (deprecated in Kubernetes 1.23+, removed in 1.25+). Kept for reference only.

- `rbac.yaml`: Role-Based Access Control definitions for security-critical
  components. Grants minimal required permissions to service accounts.

### Nginx Configurations

- `nginx_exposcholar_config.conf`: Default production Nginx configuration
  with all security features enabled. Includes bot blocker, honeypot, security
  headers, and performance optimizations.

- `nginx_exposcholar_config_SIMPLE.conf`: Simplified configuration for
  low-resource environments. Includes essential security features with reduced
  complexity.

- `nginx_exposcholar_config_OPTIMIZED.conf`: Enhanced configuration with
  additional caching, compression, and performance tuning. Suitable for
  high-traffic deployments.

## Bot Blocker Usage

### Deployment

1. **Mount bot-blocker directory**: Mount `bot-blocker/` into Nginx container
   at `/etc/nginx/bot-blocker/`:

   ```yaml
   volumes:
   - name: bot-blocker
     configMap:
       name: bot-blocker-config
   volumeMounts:
   - name: bot-blocker
     mountPath: /etc/nginx/bot-blocker/
   ```

2. **Include in nginx.conf**: The Docker Nginx configuration already includes
   bot blocker files:

   ```nginx
   include /etc/nginx/bot-blocker/*.conf;
   ```

3. **Update lists regularly**: Keep bot blocker lists current by reviewing
   and updating configuration files as new threats emerge.

### Configuration Files

**blacklist.conf**: Blocks known malicious IPs
```nginx
deny 192.0.2.0/24;  # Example: block specific IP range
```

**bots.conf**: Blocks malicious user agents
```nginx
if ($http_user_agent ~* (badbot|malicious)) {
    return 403;
}
```

**referrers.conf**: Blocks spam referrers
```nginx
if ($http_referer ~* (spamsite\.com)) {
    return 403;
}
```

**scanners.conf**: Blocks vulnerability scanners
```nginx
if ($http_user_agent ~* (nikto|nmap|sqlmap)) {
    return 403;
}
```

**whitelist.conf**: Always allow specific IPs
```nginx
allow 203.0.113.0/24;  # Example: allow specific IP range
```

### Best Practices

1. **Regular updates**: Review and update bot blocker lists monthly or when
   new threats are identified.

2. **Whitelist management**: Maintain a curated whitelist for legitimate
   services (CDNs, monitoring tools, search engines).

3. **Monitor false positives**: Review access logs to identify legitimate
   traffic that was incorrectly blocked.

4. **Test changes**: Test bot blocker updates in staging before applying to
   production.

## Honeypot Configuration

### Purpose

Honeypot endpoints are fake URLs that appear legitimate but are designed to
attract malicious traffic. Any requests to these endpoints are likely from
automated scanners or attackers.

### Deployment

1. **Mount honeypot configuration**: Mount `honeypot/honeypot.conf` into Nginx
   container:

   ```yaml
   volumes:
   - name: honeypot
     configMap:
       name: honeypot-config
   volumeMounts:
   - name: honeypot
     mountPath: /etc/nginx/honeypot/
   ```

2. **Include in nginx.conf**:
   ```nginx
   include /etc/nginx/honeypot/honeypot.conf;
   ```

3. **Configure logging**: Ensure honeypot requests are logged with a distinct
   log format for easy identification.

### Monitoring

Review honeypot logs regularly:

```bash
# View honeypot access logs
kubectl logs -n exposcholar deployment/nginx | grep honeypot

# Or if using file-based logging
tail -f /var/log/nginx/honeypot.log
```

**Actions on honeypot hits**:
- Investigate source IP addresses
- Add persistent offenders to blacklist
- Review for patterns indicating targeted attacks
- Consider blocking IP ranges if attacks are widespread

## Kubernetes Network Policies

### Overview

Network policies enforce micro-segmentation by restricting pod-to-pod
communication. Only explicitly allowed traffic is permitted, significantly
reducing the attack surface.

### Apply Network Policies

```bash
kubectl apply -f infrastructure/security/network-policies.yaml
```

### Policy Structure

Network policies are defined for each component:

- **ExpoScholar Server**: Allows ingress from Nginx and egress to PostgreSQL,
  Redis, and external APIs

- **ExpoScholar Mobile**: Allows ingress from Nginx and egress to server API

- **PostgreSQL**: Allows ingress only from server pods and egress for backups

- **Redis**: Allows ingress only from server pods

- **Nginx**: Allows ingress from external (Ingress controller) and egress to
  server and mobile pods

- **Monitoring**: Allows ingress from Prometheus and egress to all components
  for metrics collection

### Policy Examples

**Server network policy** (allows ingress from Nginx only):
```yaml
ingress:
- from:
  - podSelector:
      matchLabels:
        app: nginx
  ports:
  - protocol: TCP
    port: 8000
```

**Database network policy** (allows ingress from server only):
```yaml
ingress:
- from:
  - podSelector:
      matchLabels:
        app: exposcholar-server
  ports:
  - protocol: TCP
    port: 5432
```

### Testing Network Policies

```bash
# Test connectivity from unauthorized pod (should fail)
kubectl run -it --rm test --image=busybox --restart=Never -- \
  wget -O- http://exposcholar-server-service.exposcholar.svc.cluster.local:8000

# Test connectivity from authorized pod (should succeed)
kubectl run -it --rm test --image=busybox --restart=Never \
  --overrides='{"spec":{"containers":[{"name":"test","image":"busybox","command":["sleep","3600"]}]}}' \
  -l app=nginx -- \
  wget -O- http://exposcholar-server-service.exposcholar.svc.cluster.local:8000
```

## RBAC Configuration

### Overview

RBAC (Role-Based Access Control) defines who can perform what actions on
which resources. ExpoScholar RBAC policies follow the principle of least
privilege.

### Apply RBAC Policies

```bash
kubectl apply -f infrastructure/security/rbac.yaml
```

### Role Definitions

RBAC configuration includes:

- **Service account roles**: Minimal permissions for application service
  accounts

- **Security controller roles**: Permissions for security-related controllers
  (network policy controller, pod security controller)

- **Monitoring roles**: Permissions for Prometheus and monitoring components

- **Backup roles**: Permissions for backup CronJobs to access databases and S3

### Best Practices

1. **Least privilege**: Grant only the minimum permissions required

2. **Regular audits**: Review RBAC policies quarterly to ensure they remain
   appropriate

3. **Separate namespaces**: Use namespace-scoped roles when possible instead of
   cluster roles

4. **Document permissions**: Document why each permission is granted

## Pod Security Standards

### Overview

Pod Security Standards are the modern replacement for deprecated Pod Security
Policies (PSPs) in Kubernetes 1.23+. They use namespace labels to enforce
security policies, making them easier to manage and more compatible with
modern Kubernetes versions.

### Policy Levels

- **privileged**: No restrictions (not recommended for production)
- **baseline**: Minimal restrictions, allows common container features
- **restricted**: Maximum restrictions, follows security best practices

### Configuration Modes

- **enforce**: Pods that violate the policy are rejected (strictest mode)
- **audit**: Pods that violate the policy are allowed but violations are logged
- **warn**: Pods that violate the policy are allowed but warnings are shown

### Deployment

Apply Pod Security Standards:

```bash
kubectl apply -f infrastructure/security/pod-security-standards.yaml
```

Or update existing namespaces:

```bash
kubectl label namespace exposcholar \
  pod-security.kubernetes.io/enforce=restricted \
  pod-security.kubernetes.io/audit=restricted \
  pod-security.kubernetes.io/warn=restricted \
  --overwrite
```

### What Restricted Policy Enforces

- Non-root containers (UID != 0)
- No privilege escalation
- Drop all capabilities
- Read-only root filesystem (where possible)
- No host namespaces (network, IPC, PID)
- No host volumes
- No privileged containers

### Legacy Pod Security Policies

**Note**: Pod Security Policies (PSPs) are deprecated in Kubernetes 1.23+ and
removed in Kubernetes 1.25+. The file `pod-security-policies.yaml` is kept for
reference only and should not be used in Kubernetes 1.24+ clusters.

## Nginx Configurations

### Configuration Variants

Three Nginx configuration variants are provided:

#### Standard Configuration (`nginx_exposcholar_config.conf`)

**Features**:
- Full bot blocker integration
- Honeypot endpoints
- Security headers (X-Frame-Options, X-Content-Type-Options, etc.)
- Rate limiting
- Large file upload support (100MB)
- Gzip compression
- Static file caching
- Maintenance mode support

**Use case**: Standard production deployments with full feature set.

#### Simple Configuration (`nginx_exposcholar_config_SIMPLE.conf`)

**Features**:
- Essential bot blocker rules
- Basic security headers
- Large file upload support
- Simplified configuration

**Use case**: Low-resource environments, development, or when minimal
configuration is preferred.

#### Optimized Configuration (`nginx_exposcholar_config_OPTIMIZED.conf`)

**Features**:
- All standard features
- Enhanced caching (proxy cache, fastcgi cache)
- Advanced compression settings
- Connection pooling
- Performance tuning

**Use case**: High-traffic deployments requiring maximum performance.

### Deployment

1. **Select appropriate configuration**: Choose the variant that matches your
   requirements.

2. **Mount as nginx.conf**: Mount the selected configuration file:

   ```yaml
   volumes:
   - name: nginx-config
     configMap:
       name: nginx-config
   volumeMounts:
   - name: nginx-config
     mountPath: /etc/nginx/nginx.conf
     subPath: nginx.conf
   ```

3. **Reload Nginx**: After configuration changes:

   ```bash
   kubectl exec -n exposcholar deployment/nginx -- nginx -s reload
   ```

### Security Headers

All configurations include security headers:

```nginx
add_header X-Frame-Options "SAMEORIGIN" always;
add_header X-Content-Type-Options "nosniff" always;
add_header X-XSS-Protection "1; mode=block" always;
add_header Referrer-Policy "strict-origin-when-cross-origin" always;
add_header Content-Security-Policy "default-src 'self'" always;
```

### Rate Limiting

Rate limiting is configured to prevent abuse:

```nginx
limit_req_zone $binary_remote_addr zone=api_limit:10m rate=10r/s;
limit_req zone=api_limit burst=20 nodelay;
```

Adjust limits based on your traffic patterns and requirements.

## Operational Procedures

### Updating Bot Blocker Lists

1. **Edit configuration files**: Update `bot-blocker/*.conf` files with new
   rules

2. **Create/update ConfigMap**:
   ```bash
   kubectl create configmap bot-blocker-config \
     --from-file=bot-blocker/ \
     -n exposcholar \
     --dry-run=client -o yaml | kubectl apply -f -
   ```

3. **Reload Nginx**:
   ```bash
   kubectl rollout restart deployment/nginx -n exposcholar
   ```

### Monitoring Security Events

**Review bot blocker blocks**:
```bash
kubectl logs -n exposcholar deployment/nginx | grep "403"
```

**Review honeypot hits**:
```bash
kubectl logs -n exposcholar deployment/nginx | grep honeypot
```

**Review network policy violations** (if logging enabled):
```bash
kubectl get events -n exposcholar --field-selector reason=NetworkPolicy
```

### Testing Security Configurations

**Test bot blocker**:
```bash
# Should be blocked
curl -H "User-Agent: badbot" http://yourdomain.com/

# Should be allowed
curl -H "User-Agent: Mozilla/5.0" http://yourdomain.com/
```

**Test network policies**:
```bash
# From unauthorized pod (should fail)
kubectl run test --image=busybox --rm -it --restart=Never -- \
  wget -O- http://exposcholar-server-service.exposcholar.svc.cluster.local:8000
```

**Test RBAC**:
```bash
# Test service account permissions
kubectl auth can-i get pods --as=system:serviceaccount:exposcholar:server-sa -n exposcholar
```

## Troubleshooting

### Bot Blocker Blocking Legitimate Traffic

**Symptoms**: Legitimate users or services are being blocked.

**Solutions**:
- Review access logs to identify blocked requests
- Add legitimate IPs/user agents to whitelist
- Adjust bot blocker rules to be less aggressive
- Test changes in staging before production

### Network Policies Blocking Required Traffic

**Symptoms**: Pods cannot communicate despite network policies.

**Solutions**:
- Review network policy definitions for missing ingress/egress rules
- Check pod labels match network policy selectors
- Verify policies are applied: `kubectl get networkpolicies -n exposcholar`
- Test connectivity with `kubectl run` debug pods
- Temporarily disable network policies to isolate the issue

### RBAC Permission Denied Errors

**Symptoms**: Service accounts cannot perform required operations.

**Solutions**:
- Review RBAC policies: `kubectl get roles,rolebindings -n exposcholar`
- Check service account name matches RoleBinding subjects
- Verify permissions: `kubectl auth can-i <verb> <resource> --as=system:serviceaccount:<namespace>:<sa-name>`
- Review pod logs for specific permission errors

### Nginx Configuration Errors

**Symptoms**: Nginx fails to start or reload.

**Solutions**:
- Test configuration syntax: `nginx -t`
- Review Nginx logs: `kubectl logs -n exposcholar deployment/nginx`
- Check for syntax errors in configuration files
- Verify file paths and permissions
- Review ConfigMap contents: `kubectl get configmap nginx-config -n exposcholar -o yaml`

## Best Practices

### Security Maintenance

1. **Regular updates**: Update bot blocker lists, security policies, and Nginx
   configurations monthly or when new threats emerge.

2. **Security audits**: Conduct quarterly security audits to review policies,
   permissions, and configurations.

3. **Threat intelligence**: Subscribe to security advisories and update
   configurations based on new threats.

4. **Incident response**: Document and test incident response procedures for
   security events.

### Defense in Depth

1. **Multiple layers**: Don't rely on a single security control; use multiple
   layers (network policies, RBAC, bot blocker, etc.)

2. **Fail secure**: Default to deny, then explicitly allow required traffic.

3. **Least privilege**: Grant minimum required permissions at all levels.

4. **Monitoring**: Monitor security events and respond to anomalies promptly.

### Configuration Management

1. **Version control**: Keep all security configurations in version control.

2. **Documentation**: Document why each security control is implemented and
   how it works.

3. **Testing**: Test security configurations in staging before production.

4. **Change management**: Use change management processes for security
   configuration updates.

## Additional Resources

- **Kubernetes Network Policies**: https://kubernetes.io/docs/concepts/services-networking/network-policies/
- **Kubernetes RBAC**: https://kubernetes.io/docs/reference/access-authn-authz/rbac/
- **Pod Security Standards**: https://kubernetes.io/docs/concepts/security/pod-security-standards/
- **Nginx Security**: https://nginx.org/en/docs/http/ngx_http_core_module.html
- **OWASP Top 10**: https://owasp.org/www-project-top-ten/
- **Kubernetes Security Best Practices**: https://kubernetes.io/docs/concepts/security/

## Licensing

Unless otherwise noted, the contents of this directory are distributed under
the GNU General Public License version 3 or (at your option) any later version.
Refer to the root `LICENSE` file for complete licensing terms and conditions.

---

Copyright (C) 2025 ExpoScholar contributors.

This documentation is part of the ExpoScholar project, which is licensed under
the GNU General Public License v3.0 or later. See the LICENSE file in the
project root for full details.
