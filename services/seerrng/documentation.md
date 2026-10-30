# SeerrNG - Media and game request front-end

## Purpose

SeerrNG is the Seerr fork that adds ROMs, PC games, music, books, comics and
software to the existing movie/TV request workflow, with the same approval and
quota model. It replaces **seerr** (retired, directory kept) on the same
hostname, and fans requests out to the acquisition services: ROMarrNG for
emulation, QuestarrNG for PC games, Radarr/Sonarr for film and TV.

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

Open https://request.alimunee.com — it redirects to `/setup`. Sign in with the
Jellyfin admin account, then:

1. **Services -> Radarr / Sonarr** — add both, default quality profile.
2. **Services -> ROMarrNG** — base URL `http://romarr:6868`, integration key
   from ROMarrNG's Settings -> General (`ROMARR_SEERRNG_API_KEY`).
3. **Services -> QuestarrNG** — base URL `http://questarrng:5000`, key from
   QuestarrNG -> Settings -> API Keys, created with *SeerrNG provider only*
   scope (a SeerrNG-only key is refused by QuestarrNG's legacy routes).
4. **Users** — Jellyfin users are imported on login; approval and quotas are set
   per user.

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
