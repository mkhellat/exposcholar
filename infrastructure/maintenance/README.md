# Maintenance Mode Files

This directory contains maintenance mode assets for the ExpoScholar
infrastructure stack.

## File Inventory

- `index.html`: Maintenance landing page
- `whitelist.conf.example`: Example whitelist file (IP-based access)
- `whitelist_geo.conf.example`: Example geo-based whitelist
- `.gitkeep`: Ensures directory tracking

## Production Usage

```bash
# Prepare maintenance directory
sudo mkdir -p /opt/exposcholar/maintenance
sudo cp index.html /opt/exposcholar/maintenance/
sudo chown www-data:www-data /opt/exposcholar/maintenance -R

# Enable maintenance mode
./scripts/utils/maintenance_mode_enable.sh --reload-nginx

# Disable maintenance mode
./scripts/utils/maintenance_mode_disable.sh --reload-nginx

# Check current status
./scripts/utils/maintenance_mode_status.sh
```

## Docker Usage

Nginx containers expect maintenance assets at `/var/www/maintenance/`.
Copy `index.html` into that path before enabling maintenance mode.

## Whitelisting

```bash
# Add IP
./scripts/utils/maintenance_mode_whitelist.sh add 192.168.1.100

# List entries
./scripts/utils/maintenance_mode_whitelist.sh list

# Remove IP
./scripts/utils/maintenance_mode_whitelist.sh remove 192.168.1.100
```

Notes:
- Current implementation uses inline IP checks in Nginx.
- Advanced whitelisting (geo/IP list) can be managed via custom conf files.

## Customization

- Modify `index.html` for branding, message, or downtime estimates.
- Update styles and messaging, but keep file lightweight for quick delivery.

## Security

- Restrict access to maintenance directories (owner root or www-data).
- Audit whitelisted IPs regularly and prune stale entries.
- Remove maintenance mode immediately after maintenance completes.

---

Copyright (C) 2025 ExpoScholar contributors.

This documentation is part of the ExpoScholar project, which is licensed
under the GNU General Public License v3.0 or later. See the LICENSE file in
the project root for full details.

