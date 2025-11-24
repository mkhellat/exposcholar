# ExpoScholar Server

**Status:** active development  
**License:** GNU GPLv3-or-later (see repository root)

ExpoScholar Server is a Django 5.2 application that powers the ExpoScholar exhibition platform.  
It delivers booth and inventory management, subscription billing, payment orchestration, analytics, and a public-facing website—all aligned with the Free Software Foundation’s quality expectations.

---

## Table of Contents

1. [Project Goals](#project-goals)  
2. [Architecture Overview](#architecture-overview)  
3. [Directory Layout](#directory-layout)  
4. [System Requirements](#system-requirements)  
5. [Quick Start](#quick-start)  
6. [Configuration Reference](#configuration-reference)  
7. [Core Applications](#core-applications)  
8. [Key Services](#key-services)  
9. [Management Commands](#management-commands)  
10. [Testing & Quality](#testing--quality)  
11. [Deployment Notes](#deployment-notes)  
12. [Security Expectations](#security-expectations)  
13. [Troubleshooting](#troubleshooting)  
14. [Contributing](#contributing)

---

## Project Goals

- Provide a maintainable, Free Software backend for ExpoScholar under GNU governance.  
- Deliver a clean REST/HTML interface for exhibitors, booth managers, and admins.  
- Support the full subscription lifecycle: trials, renewals, invoicing, refunds, audit trails.  
- Offer reproducible environments via layered settings, pinned dependencies, and documented procedures.

---

## Architecture Overview

- **Framework:** Django 5.2 + Django REST Framework  
- **Language:** Python 3.11+  
- **Auth:** Custom `accounts.CustomUser`, JWT via `rest_framework_simplejwt`, hardened session middleware  
- **Storage:** SQLite for development, PostgreSQL (with Redis cache) for production  
- **Payments:** Stripe + PayPal integrations, webhook ingestion, fraud analytics  
- **Front ends:** Django templates for admin portals and the website app; REST APIs for mobile/SPA clients  
- **Settings strategy:** `config/settings/base.py` with `development.py` and `production.py` overlays, selected by `DJANGO_SETTINGS_MODULE`

Entrypoints:
- `manage.py` for CLI tasks  
- `config/asgi.py` and `config/wsgi.py` for ASGI/WSGI servers (default to `config.settings.development`)

---

## Directory Layout

```
server/
├── apps/
│   ├── accounts/      # authentication, billing, analytics, admin dashboards
│   ├── exposcholar/   # booth/item domain models, APIs, marketplace
│   └── website/       # public marketing pages and forms
├── config/            # settings package + ASGI/WSGI/URLs
├── media/             # user uploads (ignored by Git)
├── requirements/      # dependency sets (base/development/production)
├── scripts/           # bootstrap + cron helpers
├── static/            # source static assets
├── staticfiles/       # collected static files (build artifact)
├── templates/         # global templates
├── manage.py
└── README.md
```

---

## System Requirements

- GNU/Linux (developed on Arch Linux 6.17; Ubuntu/Debian recommended for deployment)  
- Python 3.11+ with `venv` or `virtualenv`  
- SQLite (bundled) for local use; PostgreSQL 14+ for production  
- Redis 7.x for production cache/session storage (optional for dev)  
- Git, Make, pkg-config, build tools for native dependencies

---

## Quick Start

```bash
cd server
python -m venv .venv
source .venv/bin/activate
pip install --upgrade pip
pip install -r requirements/development.txt

cp env.example .env         # edit with your own secrets
python manage.py migrate
python manage.py createsuperuser
python manage.py runserver
```

Visit `http://127.0.0.1:8000/` for the public site and `http://127.0.0.1:8000/admin/` for Django admin.

---

## Configuration Reference

The settings package reads environment variables; no secrets should be committed.  
Common variables:

| Variable | Description | Example |
| --- | --- | --- |
| `DJANGO_SETTINGS_MODULE` | Selects environment (defaults to `config.settings.development`). | `config.settings.production` |
| `SECRET_KEY` | Django crypto key (**required** in production). | `export SECRET_KEY=change-me` |
| `ALLOWED_HOSTS` | Comma-separated host list. | `exposcholar.org,www.exposcholar.org` |
| `DB_NAME`, `DB_USER`, `DB_PASSWORD`, `DB_HOST`, `DB_PORT` | PostgreSQL connection info. | `DB_PORT=5432` |
| `STRIPE_PUBLISHABLE_KEY`, `STRIPE_SECRET_KEY` | Stripe API credentials. | `pk_live_...` |
| `PAYPAL_CLIENT_ID`, `PAYPAL_CLIENT_SECRET`, `PAYPAL_MODE` | PayPal REST credentials. | `PAYPAL_MODE=live` |
| `BASE_URL` | Absolute base URL for emails and webhooks. | `https://expo.example.org` |
| `PAYMENT_WEBHOOK_SECRET` | Stripe webhook signing secret. | `whsec_xxx` |
| `LOG_DIR` | Production log directory. | `/var/log/exposcholar` |

See `config/settings/base.py` and `config/settings/production.py` for exhaustive lists (session policy, upload limits, email transports, cache settings).

---

## Core Applications

### `apps.accounts`
- Custom user model and authentication flows (HTML + API).  
- Subscription lifecycle: plans, quotas, expirations, renewals.  
- Payment orchestration (`payment_services`, `webhooks`) with Stripe + PayPal adapters.  
- Fraud detection, analytics dashboards, rate limiting, audit logging.  
- Custom session backend and middleware to isolate privileged sessions.

### `apps.exposcholar`
- Booth, item, category, and marketplace models.  
- REST API surface (`api_views`, serializers) for mobile/SPA clients.  
- Country management utilities and dropdown data providers.

### `apps.website`
- Marketing pages, contact forms, policy content, and entry point routes.  
- Integrates with `accounts` for login/logout redirects.

---

## Key Services

| Service | Location | Highlights |
| --- | --- | --- |
| Payments | `apps/accounts/payment_services.py` | Unified interface for Stripe/PayPal, refunds, payouts |
| Webhooks | `apps/accounts/webhooks.py` | Validates signatures, normalizes provider payloads |
| Analytics | `apps/accounts/analytics.py` | Revenue, churn, cohort metrics exposed to dashboards |
| Fraud Detection | `apps/accounts/fraud_detection.py` | Risk scoring, anomaly detection, audit hooks |
| Session Security | `apps/accounts/session_management.py` + `custom_session_backend.py` | Admin isolation, timeout handling, monitoring |
| Country Data | `apps/exposcholar/management/commands/populate_countries.py` | Seeds ISO data and media assets |

---

## Management Commands

| Command | Purpose |
| --- | --- |
| `python manage.py expired_subscriptions` | Downgrades or locks expired plans. |
| `python manage.py process_subscription_renewals` | Runs automated renewals across gateways. |
| `python manage.py populate_countries` | Populates canonical country records. |
| `python manage.py setup_admin_roles [--reset]` | Creates RBAC groups (Payment Admin, Analytics Admin, etc.). |
| `python manage.py session_stats [--user email] [--detailed]` | Summaries of active sessions. |
| `python manage.py cleanup_sessions [--admin-only\|--dry-run]` | Prunes expired sessions. |
| `python manage.py sanitize_data [--model MODEL] [--dry-run]` | Applies sanitization routines. |
| `python manage.py send_email_test --email-type TYPE --user-email EMAIL` | Exercises transactional email templates. |

Standard Django commands: `makemigrations`, `migrate`, `collectstatic`, `test`, etc.

---

## Testing & Quality

```bash
python manage.py test                     # Django test runner
python manage.py test apps.accounts       # Per-app coverage
coverage run manage.py test && coverage html
```

- Add unit tests for business rules (payments, quotas, fraud heuristics).  
- Exercise API contracts with DRF test clients.  
- Use `pytest`, `ruff`, `pyright`, or other linters by extending `requirements/development.txt`.  
- CI pipelines should run migrations, tests, and static analysis before merging.

---

## Deployment Notes

1. `export DJANGO_SETTINGS_MODULE=config.settings.production`.  
2. Install requirements: `pip install -r requirements/production.txt`.  
3. Provision PostgreSQL + Redis; ensure credentials are exported.  
4. Apply migrations and create an admin: `python manage.py migrate && python manage.py createsuperuser`.  
5. Collect static assets: `python manage.py collectstatic`.  
6. Point gunicorn/uwsgi/uvicorn to `config.wsgi:application` or `config.asgi:application`.  
7. Configure background jobs/cron via `scripts/setup_subscription_cron.sh` or your scheduler.  
8. Monitor `logs/` (payment log, audit log) and rotate via logrotate/systemd.

The `setup` helper script in the repo root outlines end-to-end bootstrap flows for automated environments.

---

## Security Expectations

- Secrets live in environment variables or secret stores—never in Git.  
- HTTPS, secure cookies, and HSTS are enforced in production settings.  
- Webhook handlers validate provider signatures; keep Stripe/PayPal secrets accurate.  
- Admin dashboards rely on RBAC groups and custom session isolation—ensure `setup_admin_roles` is run on new deployments.  
- Audit trails (database + `logs/audit.log`) should be shipped to centralized logging.  
- Review dependency updates regularly (consult `requirements/`).

---

## Troubleshooting

| Symptom | Action |
| --- | --- |
| Payment buttons hidden or disabled | Confirm Stripe/PayPal keys in `.env`; check console for SDK errors. |
| Admin dashboards show 403 | Run `setup_admin_roles` and assign the user to the required group. |
| Sessions expire instantly in dev | Ensure `DJANGO_SETTINGS_MODULE=config.settings.development` or override cookie flags locally. |
| Country dropdown empty | Execute `python manage.py populate_countries`. |
| Static assets missing in production | Rerun `collectstatic` and ensure web server serves `STATIC_ROOT`. |
| Webhook errors in logs | Verify public HTTPS endpoint and `PAYMENT_WEBHOOK_SECRET`. |

More guides live under `../docs/` (API, development, infrastructure).

---

## Contributing

1. Fork the repository and create topic branches (`feature/<slug>`).  
2. Follow GNU coding standards and the project’s Python style (PEP 8 + linting).  
3. Include tests and documentation updates with every behavioral change.  
4. Run `python manage.py test` (and configured linters) before proposing patches.  
5. Submit Merge Requests or patches referencing related issues; include rationale and reproduction steps when fixing bugs.

Community coordination happens through the ExpoScholar GNU working group. Add yourself to `AUTHORS` (upcoming) when significant contributions land.

---

## License

Copyright (C) 2025 ExpoScholar contributors

This program is free software: you can redistribute it and/or modify
it under the terms of the GNU General Public License as published by
the Free Software Foundation, either version 3 of the License, or
(at your option) any later version.

This program is distributed in the hope that it will be useful,
but WITHOUT ANY WARRANTY; without even the implied warranty of
MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
GNU General Public License for more details.

You should have received a copy of the GNU General Public License
along with this program.  If not, see <https://www.gnu.org/licenses/>.

**IMPORTANT: Additional Restrictions**

This software includes additional restrictions beyond standard GPLv3.
These restrictions limit usage to non-commercial educational purposes
and prohibit redistribution. See the LICENSE file for the complete
"ADDITIONAL RESTRICTIONS - NON-COMMERCIAL USE" section.

This license does NOT qualify as an open source license under the
Open Source Definition due to the non-commercial restrictions.
