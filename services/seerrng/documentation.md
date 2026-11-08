# SeerrNG - RETIRED (replaced by Seerr)

**Status**: Stopped. seerrng is listed in RETIRED_SERVICES inside
scripts/start-all.sh. Seerr now answers request.alimunee.com. The SeerrNG
data remains at /storage/data/seerrng/config for rollback or migration.

**2026-11-09**: Replaced by Seerr. This directory and data are retained for
reference and rollback. Seerr now answers request.alimunee.com.

## Purpose

SeerrNG is the Seerr fork that adds ROMs, PC games, music, books, comics and
software to the existing movie/TV request workflow. It was replaced by **seerr**
on 2026-11-09 and is kept for reference and rollback. It used to fan requests out
to ROMarrNG for emulation, QuestarrNG for PC games, and Radarr/Sonarr for film
and TV.

## Configuration

| Image | `ghcr.io/snapetech-org/seerrng:latest` |
| Data | `/storage/data/seerrng/config` |
| Port | `5055` |
| User | UID/GID `1000:1000` (image default) |

### Environment Variables

| Variable | Description | Default |
| -------- | ----------- | ------- |
| `PORT` | HTTP port | `5055` |
| `LOG_LEVEL` | Log verbosity | `info` |
| `TZ` | Timezone | `Asia/Kuala_Lumpur` |

Application settings (Jellyfin connection, request providers, notifications)
live in `/app/config`, not in the environment.

### Ports
- **5055**: web UI and API

### Domains
- **External**: https://request.alimunee.com
- **Internal**: http://seerrng:5055

## Dependencies

- **Networks**: `proxy`
- **Storage**: `/storage/data/seerrng/config`
- **External Services**: Jellyfin (library), Radarr, Sonarr, ROMarrNG, QuestarrNG

## Setup

### 1. Storage
```bash
sudo mkdir -p /storage/data/seerrng/config
sudo chown -R 1000:1000 /storage/data/seerrng/
```

### 2. Deploy
```bash
cd /HOMELAB/services/seerrng
docker compose up -d
```

### 3. Setup wizard

**Already completed** — this install's data was migrated from the retired
`seerr` (see *Migration from seerr* below), so the app opens at `/login`, not
`/setup`. The Jellyfin admin signs in as before.

If it were ever a fresh install, the wizard would ask for the Jellyfin admin
login and then: **Services -> Radarr / Sonarr**, then the NG providers
(`/api/v1/settings/software-acquisition`, providers `romarr` and `questarr`),
then approval and quotas per user.

## Migration from seerr

`seerr`'s data was carried over with the fork's own tool — lossless, per its
report: 582 rows in, 582 out, `foreign_key_check` passed, zero dropped settings
paths. Requests, media, seasons, watchlists, the single Jellyfin-linked user,
Radarr (2 entries), Sonarr, Jellyfin (same API key, server id, libraries),
notifications and jobs all came across, and `main.apiKey` is unchanged, so
Radarr/Sonarr still authenticate to Seerr.

The tool ships in the repo, not the image (`deploy/seerrng-migrate.mjs`). It
demands a **newly initialized** target, and it reads the source without writing:

```bash
docker compose stop

docker run --rm \
  -v /storage/data/jellyseerr:/src \
  -v /storage/data/seerrng/config:/tgt \
  -v /path/to/seerrng-migrate.mjs:/app/seerrng-migrate.mjs:ro \
  --entrypoint node ghcr.io/snapetech-org/seerrng:latest \
  /app/seerrng-migrate.mjs --direction seerr-to-seerrng \
  --source-dir /src --target-dir /tgt          # add --apply to write
```

Three traps, all schema drift rather than data loss:

1. **The source mount must be read-write.** The source database is in WAL mode,
   and a `:ro` mount cannot create the `-shm` file, so SQLite answers
   `unable to open database file`. Run the migration against a copy.
2. **Seerr allows NULLs that SeerrNG does not.** 23 `season` rows with a NULL
   `mediaId` and 4 `season_request` rows with a NULL `requestId` (leftovers from
   deleted media) violate the target's NOT NULL constraints and abort the whole
   transaction with `NOT NULL constraint failed`. Delete those rows from the
   copy first; the import then passes `foreign_key_check`.
3. **A stale `seerr_migration_lock` row in the target** makes the tool refuse
   with *"Target database is not empty"*. SeerrNG writes that row at first boot;
   clear it before migrating.

Back up the target before migrating: `/storage/data/seerrng/config.pre-migration-*`
holds the pre-import state.


## Usage

- Request types are grouped: Retro (ROM platforms) routes to ROMarrNG, Modern
  (PC variants) routes to QuestarrNG, and film/TV to Radarr/Sonarr.
- A ROM request only completes when ROMarrNG reports the file imported into the
  RomM library root — "requested" is not "available".
- Requester-facing downloads are proxied through SeerrNG; the provider
  credentials never reach the browser.

## Integration

```
SeerrNG ──► ROMarrNG  (ROM / emulation requests)
        └─► QuestarrNG (PC game requests)
        └─► Radarr / Sonarr (film, TV)
```

The old `seerr` container is stopped and listed in `RETIRED_SERVICES` inside
`scripts/start-all.sh`, so `start-all.sh` will not bring it back. Its data stays
at `/storage/data/jellyseerr`; SeerrNG's migration path can import it if the
request history is ever wanted.

## Troubleshooting

#### The domain answers 404 instead of the setup wizard
The container is unhealthy and Traefik has filtered it out of its config. Check
`docker ps` for `(unhealthy)` first — a bad healthcheck removes the route
entirely, so this looks like a routing bug and is not one.

#### Requests dispatch but never arrive
The provider base URL must be the container name (`http://romarr:6868`), not the
public hostname: the request is made server-side, from inside the `proxy`
network.

### Health Check
```bash
docker compose ps
curl -s -o /dev/null -w '%{http_code}\n' http://localhost:5055/api/v1/status
```

## Backup

### Data to Backup
- **Configuration**: `/storage/data/seerrng/config/`

### Restore Process
1. `docker compose down`
2. Restore `/storage/data/seerrng/config`
3. `docker compose up -d`
4. Confirm existing users and request history survive the restore.
