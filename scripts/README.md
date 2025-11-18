# Scripts Overview

This directory hosts operational scripts grouped by purpose. Most workflows
are exposed through the root `Makefile`, but the underlying scripts are
documented here for reference and advanced usage.

## Structure

| Path       | Purpose                                        |
|------------|------------------------------------------------|
| `setup/`   | Environment setup and cleanup helpers          |
| `debug/`   | Diagnostics for sync, database, and Flutter    |
| `utils/`   | Maintenance mode, bot blocker, user helpers    |
| `deploy/`  | VPS deployment tooling                         |
| `release/` | Release automation scripts                     |

## Setup Scripts

- `clean_start.sh`, `clean_start_with_path.sh` – stop running processes,
  reset Android/Flutter tooling, and relaunch a clean emulator session.
- (If present) `setup.sh` – legacy bootstrap script; prefer `make setup`.

### Usage

```bash
./scripts/setup/clean_start.sh
# With custom SDK path:
ANDROID_SDK_ROOT=... ./scripts/setup/clean_start_with_path.sh
```

## Debug Scripts

- `run_debug_database.sh` – launch server DB with debug tooling
- `run_flutter_with_debug.sh` – run Flutter with additional logging
- `debug_booth_creation.py`, `debug_item_sync.py`, `debug_sync.py`,
  `analyze_debug_output.sh`, `debug_sync.sh`, etc.
- `monitor_logs.sh`, `debug_sync.sh`, `debug_sync.py`

### Usage

```bash
./scripts/debug/run_debug_database.sh
./scripts/debug/run_flutter_with_debug.sh
python scripts/debug/debug_booth_creation.py
```

## Utility Scripts

- Maintenance mode controls:
  - `maintenance_mode_enable.sh`
  - `maintenance_mode_disable.sh`
  - `maintenance_mode_status.sh`
  - `maintenance_mode_whitelist.sh`
- Bot blocker automation:
  - `bot_blocker_enable.sh`, `bot_blocker_disable.sh`
  - `bot_blocker_update.sh`, `bot_blocker_status.sh`
- User/plan helpers:
  - `create_test_user.py`
  - `check_subscription_plans.py`
- Misc utilities:
  - `push_to_vm.sh`, `create_dummy_video.sh`

### Usage Examples

```bash
# Enable maintenance mode and reload nginx
sudo ./scripts/utils/maintenance_mode_enable.sh --reload-nginx

# Add an IP to maintenance whitelist
./scripts/utils/maintenance_mode_whitelist.sh add 192.168.1.10

# Update bot blocker lists
./scripts/utils/bot_blocker_update.sh

# Create a test user (inside virtualenv)
cd server && source .venv/bin/activate
python ../scripts/utils/create_test_user.py
```

## Deploy and Release Scripts

- `deploy/vps-deploy.sh` – helper for pushing builds/config to a VPS
- `release/release.sh` – automates tagging, building, and publishing
  (ensure prerequisites such as git clean tree and credentials)

## Makefile Integration

Many scripts are wrapped by `make` targets:

```bash
make setup           # Composite setup tasks
make docker-build    # Builds Docker images (uses docker/ assets)
make backup          # Runs backup automation hooks
make security        # Applies security tooling
```

Prefer these targets when available; invoke scripts directly for advanced
scenarios or custom automation.

## Contributing Scripts

1. Pick the correct subdirectory based on purpose.
2. Make scripts executable (`chmod +x`).
3. Document the script here and in code (`--help`).
4. Handle errors and exit codes cleanly.
5. Avoid hard-coded environment-specific paths; use env vars where possible.
6. Consider adding a Makefile target if the script will be used frequently.
