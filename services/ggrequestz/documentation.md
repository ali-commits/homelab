# GG Requestz - Game discovery and request portal

## Purpose

GG Requestz is a standalone game discovery and request front-end: it browses
IGDB, cross-references what is already in the RomM library, filters by ESRB and
content rules, and posts approved requests to ROMarrNG's webhook. It overlaps
SeerrNG deliberately — SeerrNG is the household request UI for everything
(film, TV, ROMs, PC games), while GG Requestz is a games-only portal with its own
users, global content controls and public-facing discovery.

## Configuration

| Image | `ghcr.io/xtreemmak/ggrequestz:latest` |
| Data | `/storage/data/ggrequestz/{postgres,redis,logs}` |
| Port | `3000` |

### Environment Variables

| Variable | Description | Required |
| -------- | ----------- | -------- |
| `IGDB_CLIENT_ID` / `IGDB_CLIENT_SECRET` | Catalog. Without them the UI loads with no games. | Yes |
| `POSTGRES_*` | Database (`ggrequestz-postgres`) | Yes |
| `REDIS_URL` | Cache (`ggrequestz-redis`) | Recommended |
| `SESSION_SECRET` | Signs session cookies; the app refuses to start without it | Yes |
| `AUTH_METHOD` | `basic` (local accounts) or `oidc` | Yes |
| `LIBRARY_KIND` / `LIBRARY_URL` | RomM cross-reference | `romm` / `http://romm:8080` |
| `LIBRARY_PUBLIC_URL` | Browser-facing RomM base for "Play in RomM" and covers | `https://rom.alimunee.com` |
| `LIBRARY_USERNAME` / `LIBRARY_PASSWORD` | RomM service account (`roms.read`) | Yes |
| `LIBRARY_SYNC_ENABLED` | Local library index so search does not walk RomM | `true` |
| `REQUEST_WEBHOOK_URL` | Where approved requests are POSTed | ROMarrNG webhook |
| `ORIGIN` / `PUBLIC_SITE_URL` | Canonical origin for CSRF and OIDC redirects | `https://discover.alimunee.com` |

### Ports
- **3000**: web UI and API (`/api/docs` serves the OpenAPI spec)

### Domains
- **External**: https://discover.alimunee.com
- **Internal**: http://ggrequestz:3000

## Dependencies

- **Networks**: `proxy`, `ggrequestz_internal` (app ↔ postgres/redis), `db_network` (postgres)
- **Storage**: `/storage/data/ggrequestz/postgres`, `/storage/data/ggrequestz/redis`, `/storage/data/ggrequestz/logs`
- **External Services**: IGDB, RomM, ROMarrNG

## Setup

### 1. Storage
```bash
sudo mkdir -p /storage/data/ggrequestz/{postgres,redis,logs}
sudo chown -R 1000:1000 /storage/data/ggrequestz/
```

### 2. Deploy
```bash
cd /HOMELAB/services/ggrequestz
docker compose up -d
```

### 3. Configure
1. https://discover.alimunee.com — register the first account, which is granted
   admin (`AUTH_METHOD=basic`).
2. Admin -> Settings -> Content Filtering: ESRB ceiling and genre blocks.
3. Admin -> Settings -> Library: RomM at `http://romm:8080` with the
   `ggrequestz` service account.
4. Admin -> Settings -> Webhook: `request.auto_approve` decides whether a
   submitted request is forwarded immediately or waits for approval. In v1.5.0+
   **approval gates fulfilment**, so with auto-approve off nothing reaches
   ROMarrNG until an admin approves.
5. Admin -> API Keys: mint scoped keys for scripts.

## Usage

- Search cross-references the library, so "already owned" is visible before
  requesting.
- `LIBRARY_SYNC_ENABLED=true` walks the whole RomM library on a timer and stores
  the index in Postgres; without it, every listing query goes to RomM.
- Global content controls override per-user preferences — that is the point of
  them, and it surprises people who set both.

## Integration

```
GG Requestz ──(LIBRARY_URL)──► RomM        "do we own it?"
            └─(REQUEST_WEBHOOK_URL)─► ROMarrNG  "go and get it"
```

The webhook URL carries ROMarrNG's API key:

```
http://romarr:6868/api/v1/webhook/ggrequestz?apikey=<ROMARR_API_KEY>
```

`ROMARR_API_KEY` is pinned in `services/romarr/.env` precisely so this URL
survives restarts. If the two ever diverge, approved requests fail with 401 and
nothing appears in ROMarrNG's queue.

## Troubleshooting

#### "Library sync failed for romm: ROMM is unavailable (http_401)"
The `ggrequestz` RomM account does not exist or lacks `roms.read`. RomM issues a
token with only the scopes the account holds, so an under-privileged account
logs in fine and then 403s — or 401s if the user is missing entirely.

#### "IGDB API credentials not found"
Empty `IGDB_CLIENT_ID` / `IGDB_CLIENT_SECRET`. The container is healthy; the
catalog is empty and the error repeats in the logs on every cache warm-up.

#### Requests approved but ROMarrNG stays empty
Check `REQUEST_WEBHOOK_URL` — wrong key gives 401, wrong host gives a connection
refused that only appears in the GG Requestz logs.

### Health Check
```bash
docker compose ps
docker exec ggrequestz node /app/scripts/healthcheck.cjs
```

## Backup

### Data to Backup
- **Database**: `/storage/data/ggrequestz/postgres/` (`pg_dump` preferred over a
  live directory copy)
- **Configuration**: `/storage/data/ggrequestz/.env` — lives in the service
  directory, gitignored and outside `/storage/data`, so copy it beside the dumps

### Restore Process
1. `docker compose down`
2. Restore the Postgres dump, then `/storage/data/ggrequestz/redis` can be left
   empty — it is a cache
3. `docker compose up -d`
4. Confirm users can log in and the library cross-reference returns results.
