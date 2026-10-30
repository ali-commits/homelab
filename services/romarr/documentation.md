# ROMarrNG - ROM acquisition

## Purpose

ROMarrNG is the acquisition half of the game stack: given a ROM request it
searches Prowlarr, hands the release to qBittorrent, verifies what arrives, and
files it into the RomM library tree. It is the *arr equivalent for emulation
content, and it is what SeerrNG and GG Requestz both call when a game request is
approved.

Without it, both front-ends can only record requests — nothing gets downloaded.

## Configuration

| Image | `ghcr.io/snapetech-org/romarrng:latest` |
| Data | `/storage/data/romarr/config` (this is the install) |
| Library | `/storage/Games/roms` → `/roms` |
| Downloads | `/storage/media/downloads` → `/downloads` |
| Port | `6868` |

### Environment Variables

| Variable | Description | Value |
| -------- | ----------- | ----- |
| `PROWLARR_URL` / `PROWLARR_API_KEY` | Release search | `http://prowlarr:9696` |
| `LIBRARY_KIND` / `LIBRARY_URL` | Library backend | `romm` / `http://romm:8080` |
| `LIBRARY_USERNAME` / `LIBRARY_PASSWORD` | RomM account ROMarrNG uses | from `.env` |
| `LIBRARY_PATH` | Where finished ROMs are filed, inside the container | `/roms` |
| `QBITTORRENT_URL` / `_USER` / `_PASS` | Download client | `http://qbittorrent:8080` |
| `QBITTORRENT_CATEGORY` | Category label for its downloads | `romarr` |
| `ROMARR_API_KEY` | Pinned API key — also embedded in GG Requestz's webhook URL | from `.env` |
| `PUID` / `PGID` / `UMASK` | Ownership of newly filed ROMs | `1000` / `1000` / `002` |

**Environment seeds on first run only.** After that the Settings page is the
authority and editing `.env` has no effect. This is upstream behaviour, not a
mount problem.

### Ports
- **6868**: web UI and API

### Domains
- **External**: https://romarr.alimunee.com
- **Internal**: http://romarr:6868

## Dependencies

- **Networks**: `proxy` (it must reach Prowlarr, qBittorrent and RomM by name)
- **Storage**: `/storage/data/romarr/config`, `/storage/Games/roms`, `/storage/media/downloads`
- **External Services**: Prowlarr, qBittorrent, RomM

## Setup

### 1. Storage
```bash
sudo mkdir -p /storage/data/romarr/config
sudo chown -R 1000:1000 /storage/data/romarr/
```

### 2. Deploy
```bash
cd /HOMELAB/services/romarr
docker compose up -d
```

### 3. First run
1. https://romarr.alimunee.com — the first visit claims the install with a
   password (`ROMARR_PASSWORD` in `.env` skips even that window).
2. The RomM `romarr` account must exist in RomM, or the System page shows RomM
   as unreachable with `401`.
3. Settings -> General: copy the **API key** and the **SeerrNG integration key**;
   they go into GG Requestz and SeerrNG respectively.
4. Settings -> Media Management: confirm the download-client path map shows
   qBittorrent's `/downloads` resolving to `/downloads`.

### 4. Request delivery

Requests arrive one of two ways:

```bash
# From GG Requestz (its REQUEST_WEBHOOK_URL):
http://romarr:6868/api/v1/webhook/ggrequestz?apikey=<ROMARR_API_KEY>
```

or from SeerrNG's ROMarrNG provider entry (`http://romarr:6868` + integration
key). Both end in the same queue.

## Usage

- **System page** is the honest status: Prowlarr, qBittorrent, RomM and the
  library path are each probed.
- **Wanted / Queue / History** mirror the *arr pages; `Wanted` is requested but
  not yet imported.
- ROMs are filed by platform. A release with no recognisable platform lands in
  the unmatched area rather than being dropped.

## Integration

- **Prowlarr** — indexers, shared with Radarr/Sonarr.
- **qBittorrent** — same client as the film/TV stack, category `romarr`.
- **RomM** — destination library, and the source of "already owned".
- **SeerrNG** — request provider for Retro platforms.
- **GG Requestz** — posts approved requests to the webhook above.
- **QuestarrNG** — the PC-game counterpart; ROMarrNG does not handle PC games.

## Troubleshooting

#### `romm auth failed with status 401` on every call
The RomM service account is missing or the password differs. Create
`romarr` in RomM first, then restart this container so it re-authenticates.

#### Files land in a directory nothing scans
`LIBRARY_PATH` is the path **inside the container**, and the bind mount must be
the tree RomM scans (`/storage/Games/roms`). A wrong host side starts, reports
healthy and files ROMs where no library looks — check the System page, then the
mount.

#### The domain returns 404 while the container is fine
Traefik v3 drops unhealthy containers from its config. The image has no
`wget`/`curl`; the healthcheck uses `python3`. Keep it that way.

### Health Check
```bash
docker compose ps
docker exec traefik wget -qO- http://romarr:6868/api/health
```

## Backup

### Data to Backup
- **Configuration**: `/storage/data/romarr/config/` — `romarr.json` holds the
  API key, password hash, indexer setup and history. Lose it and the install
  resets, including the key GG Requestz embeds.

### Restore Process
1. `docker compose down`
2. Restore `/storage/data/romarr/config`
3. `docker compose up -d`
4. Confirm `ROMARR_API_KEY` still matches the value in
   `services/ggrequestz/.env`, otherwise approved requests silently 401.
