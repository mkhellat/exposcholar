# Maintenance Mode

This directory contains assets and configurations for enabling maintenance mode
in ExpoScholar. Maintenance mode allows you to display a maintenance page to
users while performing system updates, migrations, or other maintenance
operations.

## Overview

Maintenance mode provides a professional way to inform users that the system is
temporarily unavailable for maintenance. It includes:

- **Maintenance page**: Customizable HTML page displayed to users during
  maintenance

- **Whitelisting**: Ability to allow specific IP addresses or geographic
  regions to access the site during maintenance

- **Nginx integration**: Seamless integration with Nginx reverse proxy for
  automatic maintenance page serving

- **Script support**: Utility scripts (if available) for easy enable/disable
  operations

## File Inventory

- `index.html`: Maintenance landing page with professional styling and
  messaging. This is the HTML file served to users when maintenance mode is
  enabled.

- `whitelist.conf.example`: Example Nginx configuration for IP-based
  whitelisting. Demonstrates how to allow specific IP addresses to bypass
  maintenance mode.

- `whitelist_geo.conf.example`: Example Nginx configuration for
  geographic-based whitelisting. Shows how to allow access based on geographic
  location (country codes).

- `.gitkeep`: Ensures the directory is tracked in Git even when empty.

## Maintenance Page

### Customization

The `index.html` file can be customized to match your branding and messaging:

**Key elements to customize**:
- **Title and heading**: Update page title and main heading
- **Message**: Modify the maintenance message to inform users about the
  maintenance window
- **Estimated downtime**: Update the estimated completion time
- **Contact information**: Add support email or contact details
- **Styling**: Modify CSS for branding colors and layout
- **Logo**: Add your organization logo

**Best practices**:
- Keep the page lightweight for quick loading
- Use clear, professional language
- Provide estimated completion time if known
- Include contact information for urgent issues
- Ensure mobile responsiveness

### Styling

The maintenance page uses inline CSS for simplicity and fast loading. Key
styling features:

- **Responsive design**: Works on desktop, tablet, and mobile devices
- **Centered layout**: Content is centered both horizontally and vertically
- **Professional appearance**: Clean, modern design suitable for production use
- **Accessibility**: Proper HTML structure and semantic elements

## Deployment

### Production Deployment (Traditional Server)

For traditional server deployments:

1. **Create maintenance directory**:
   ```bash
   sudo mkdir -p /opt/exposcholar/maintenance
   ```

2. **Copy maintenance page**:
   ```bash
   sudo cp infrastructure/maintenance/index.html /opt/exposcholar/maintenance/
   ```

3. **Set permissions**:
   ```bash
   sudo chown www-data:www-data /opt/exposcholar/maintenance -R
   sudo chmod 644 /opt/exposcholar/maintenance/index.html
   ```

4. **Configure Nginx**: Update Nginx configuration to serve maintenance page
   when enabled (see Nginx Configuration section)

### Docker Deployment

For Docker/containerized deployments:

1. **Mount maintenance directory**: Ensure maintenance assets are available at
   `/var/www/maintenance/` in Nginx container:

   ```yaml
   volumes:
   - ./infrastructure/maintenance:/var/www/maintenance:ro
   ```

2. **Update Nginx config**: Nginx configuration should check for maintenance
   mode and serve `index.html` accordingly

### Kubernetes Deployment

For Kubernetes deployments:

1. **Create ConfigMap**:
   ```bash
   kubectl create configmap maintenance-page \
     --from-file=index.html=infrastructure/maintenance/index.html \
     -n exposcholar
   ```

2. **Mount in Nginx deployment**:
   ```yaml
   volumes:
   - name: maintenance-page
     configMap:
       name: maintenance-page
   volumeMounts:
   - name: maintenance-page
     mountPath: /var/www/maintenance
   ```

## Enabling Maintenance Mode

### Method 1: Using Utility Scripts (If Available)

If maintenance mode utility scripts are available in `scripts/utils/`:

```bash
# Enable maintenance mode
./scripts/utils/maintenance_mode_enable.sh --reload-nginx

# Disable maintenance mode
./scripts/utils/maintenance_mode_disable.sh --reload-nginx

# Check current status
./scripts/utils/maintenance_mode_status.sh
```

### Method 2: Manual Nginx Configuration

1. **Update Nginx configuration** to check for maintenance mode flag:

   ```nginx
   # At the top of server block
   if (-f /var/www/maintenance/maintenance.enabled) {
       return 503;
   }
   
   error_page 503 @maintenance;
   location @maintenance {
       root /var/www/maintenance;
       rewrite ^(.*)$ /index.html break;
   }
   ```

2. **Create maintenance flag file**:
   ```bash
   touch /var/www/maintenance/maintenance.enabled
   ```

3. **Reload Nginx**:
   ```bash
   nginx -s reload
   # Or in Kubernetes
   kubectl exec -n exposcholar deployment/nginx -- nginx -s reload
   ```

4. **Disable maintenance mode**:
   ```bash
   rm /var/www/maintenance/maintenance.enabled
   nginx -s reload
   ```

### Method 3: Kubernetes ConfigMap Toggle

1. **Create maintenance ConfigMap**:
   ```bash
   kubectl create configmap maintenance-mode \
     --from-literal=enabled=true \
     -n exposcholar
   ```

2. **Update Nginx to read ConfigMap** and serve maintenance page when enabled

3. **Disable**:
   ```bash
   kubectl patch configmap maintenance-mode \
     -n exposcholar \
     --type merge \
     -p '{"data":{"enabled":"false"}}'
   ```

## Whitelisting

### IP-Based Whitelisting

Allow specific IP addresses to access the site during maintenance:

1. **Create whitelist file** based on `whitelist.conf.example`:

   ```nginx
   # /etc/nginx/whitelist.conf
   geo $maintenance_whitelist {
       default 0;
       203.0.113.0/24 1;  # Office network
       198.51.100.50 1;    # Admin IP
   }
   
   # In server block
   if ($maintenance_whitelist = 0) {
       return 503;  # Show maintenance page
   }
   ```

2. **Include in Nginx configuration**:
   ```nginx
   include /etc/nginx/whitelist.conf;
   ```

3. **Reload Nginx**

### Geographic Whitelisting

Allow access based on geographic location:

1. **Install GeoIP module** (if not already installed):
   ```bash
   # Ubuntu/Debian
   sudo apt-get install nginx-module-geoip
   
   # Or use MaxMind GeoIP2
   ```

2. **Create geo whitelist** based on `whitelist_geo.conf.example`:

   ```nginx
   geo $country_code $maintenance_geo_whitelist {
       default 0;
       US 1;  # Allow United States
       CA 1;  # Allow Canada
   }
   ```

3. **Include in Nginx configuration** and reload

### Using Utility Scripts

If whitelist management scripts are available:

```bash
# Add IP to whitelist
./scripts/utils/maintenance_mode_whitelist.sh add 192.168.1.100

# List whitelisted IPs
./scripts/utils/maintenance_mode_whitelist.sh list

# Remove IP from whitelist
./scripts/utils/maintenance_mode_whitelist.sh remove 192.168.1.100
```

## Nginx Configuration

### Basic Maintenance Mode

Simple configuration that serves maintenance page when flag file exists:

```nginx
server {
    listen 80;
    server_name yourdomain.com;
    
    # Check for maintenance mode
    if (-f /var/www/maintenance/maintenance.enabled) {
        return 503;
    }
    
    # Maintenance page
    error_page 503 @maintenance;
    location @maintenance {
        root /var/www/maintenance;
        rewrite ^(.*)$ /index.html break;
        add_header Cache-Control "no-cache, no-store, must-revalidate";
        add_header Pragma "no-cache";
        add_header Expires "0";
    }
    
    # Normal site configuration
    location / {
        proxy_pass http://exposcholar-server:8000;
        # ... other proxy settings
    }
}
```

### Advanced Configuration with Whitelisting

Configuration that allows whitelisted IPs during maintenance:

```nginx
# Include whitelist
include /etc/nginx/whitelist.conf;

server {
    listen 80;
    server_name yourdomain.com;
    
    # Maintenance mode check with whitelist
    set $maintenance 0;
    if (-f /var/www/maintenance/maintenance.enabled) {
        set $maintenance 1;
    }
    if ($maintenance_whitelist = 1) {
        set $maintenance 0;
    }
    
    if ($maintenance = 1) {
        return 503;
    }
    
    error_page 503 @maintenance;
    location @maintenance {
        root /var/www/maintenance;
        rewrite ^(.*)$ /index.html break;
    }
    
    # Normal site configuration
    location / {
        proxy_pass http://exposcholar-server:8000;
    }
}
```

## Operational Procedures

### Pre-Maintenance Checklist

Before enabling maintenance mode:

1. **Notify users**: Send maintenance notifications via email, in-app
   notifications, or status page

2. **Schedule maintenance window**: Choose low-traffic hours when possible

3. **Prepare maintenance page**: Customize `index.html` with relevant
   information

4. **Configure whitelisting**: Add IPs for team members who need access

5. **Test in staging**: Verify maintenance mode works correctly in staging
   environment

6. **Backup systems**: Ensure backups are current before maintenance

### Enabling Maintenance Mode

1. **Final checks**: Verify all pre-maintenance tasks are complete

2. **Enable maintenance mode**: Use script or manual method

3. **Verify maintenance page**: Test that maintenance page is displayed:
   ```bash
   curl http://yourdomain.com/
   ```

4. **Test whitelisting**: Verify whitelisted IPs can still access the site

5. **Monitor logs**: Watch Nginx logs for any issues:
   ```bash
   tail -f /var/log/nginx/access.log
   ```

### During Maintenance

1. **Monitor maintenance page**: Ensure it's being served correctly

2. **Check whitelisted access**: Verify team members can access the site

3. **Perform maintenance tasks**: Execute planned maintenance operations

4. **Test changes**: Verify maintenance work is successful

### Disabling Maintenance Mode

1. **Final verification**: Ensure all maintenance tasks are complete

2. **Disable maintenance mode**: Use script or remove flag file

3. **Verify site is accessible**: Test that normal site is displayed

4. **Monitor for issues**: Watch for any problems after maintenance

5. **Notify users**: Send completion notification

## Best Practices

### Communication

1. **Advance notice**: Notify users at least 24-48 hours before maintenance

2. **Clear messaging**: Use clear, professional language in maintenance page

3. **Estimated duration**: Provide realistic time estimates

4. **Status updates**: Update maintenance page if duration changes

5. **Completion notification**: Notify users when maintenance is complete

### Timing

1. **Low-traffic hours**: Schedule maintenance during periods of low usage

2. **Time zones**: Consider users in different time zones

3. **Business hours**: Avoid maintenance during critical business periods

4. **Duration**: Keep maintenance windows as short as possible

### Testing

1. **Staging first**: Always test maintenance mode in staging

2. **Whitelist testing**: Verify whitelisting works before production

3. **Rollback plan**: Have a plan to quickly disable maintenance mode if needed

4. **Monitoring**: Monitor logs and metrics during maintenance

### Security

1. **Restrict access**: Only allow necessary IPs in whitelist

2. **Audit whitelist**: Regularly review and remove stale whitelist entries

3. **Secure maintenance page**: Ensure maintenance page itself is secure

4. **Remove maintenance mode**: Always disable maintenance mode after completion

## Troubleshooting

### Maintenance Page Not Displaying

**Symptoms**: Users see normal site or error pages instead of maintenance page.

**Solutions**:
- Verify maintenance flag file exists: `ls -la /var/www/maintenance/maintenance.enabled`
- Check Nginx configuration syntax: `nginx -t`
- Review Nginx error logs: `tail -f /var/log/nginx/error.log`
- Verify file permissions: Maintenance page must be readable by Nginx user
- Test maintenance page directly: `curl http://localhost/maintenance/index.html`

### Whitelisting Not Working

**Symptoms**: Whitelisted IPs still see maintenance page.

**Solutions**:
- Verify IP is in whitelist: Check whitelist configuration file
- Test geo location detection: Verify GeoIP module is working
- Check Nginx configuration: Ensure whitelist logic is correct
- Review Nginx access logs: Check if requests are being logged
- Test from whitelisted IP: Use `curl` from whitelisted IP to verify

### Cannot Disable Maintenance Mode

**Symptoms**: Maintenance mode cannot be disabled or site remains in maintenance.

**Solutions**:
- Verify flag file is removed: `rm /var/www/maintenance/maintenance.enabled`
- Check for multiple flag files: Search for other maintenance.enabled files
- Reload Nginx: `nginx -s reload` or restart Nginx service
- Review Nginx configuration: Ensure maintenance check logic is correct
- Check for cached responses: Clear browser cache or use incognito mode

### Performance Issues During Maintenance

**Symptoms**: Maintenance page loads slowly or times out.

**Solutions**:
- Optimize maintenance page: Minimize HTML/CSS size
- Check Nginx performance: Review Nginx worker processes and connections
- Verify file system: Ensure maintenance directory is on fast storage
- Review server resources: Check CPU, memory, and disk I/O
- Simplify maintenance page: Remove heavy assets or scripts

## Additional Resources

- **Nginx Documentation**: https://nginx.org/en/docs/
- **Nginx GeoIP Module**: https://nginx.org/en/docs/http/ngx_http_geoip_module.html
- **HTTP Status Codes**: https://developer.mozilla.org/en-US/docs/Web/HTTP/Status/503
- **Maintenance Mode Best Practices**: Industry standards for maintenance pages

## Licensing

Unless otherwise noted, the contents of this directory are distributed under
the GNU General Public License version 3 or (at your option) any later version.
Refer to the root `LICENSE` file for complete licensing terms and conditions.

---

Copyright (C) 2025 ExpoScholar contributors.

This documentation is part of the ExpoScholar project, which is licensed under
the GNU General Public License v3.0 or later. See the LICENSE file in the
project root for full details.
