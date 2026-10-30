# QuestarrNG - PC game catalog and acquisition

## Purpose

QuestarrNG is an *arr-inspired PC game manager. It supplies IGDB catalog data to
SeerrNG (so the request UI can browse games without holding IGDB credentials),
and it performs the actual PC-game acquisition: search through Prowlarr, hand
off to qBittorrent, import the result, and stream the imported files back to
SeerrNG for the requester.

It handles **PC games only**. Console and handheld ROMs belong to ROMarrNG.

## Configuration

| Image | `ghcr.io/snapetech-org/questarrng:latest` |
| Data | `/storage/data/questarrng/data` (SQLite + request ledger) |
| Game files | `/storage/Games/pc` → `/data` |
| Downloads | `/storage/media/downloads` → `/downloads` |
| Port | `5000` |

### Environment Variables

| Variable | Description | Value |
| -------- | ----------- | ----- |
| `PORT` | HTTP port | `5000` |
| `TRUST_PROXY` | Trust `X-Forwarded-*` from Traefik for rate limiting | `1` |
| `IGDB_CLIENT_ID` / `IGDB_CLIENT_SECRET` | Catalog source. Absent, the app runs but every search fails. | from `.env` |
| `PROWLARR_URL` / `PROWLARR_API_KEY` | Release search | `http://prowlarr:9696` |
| `QBITTORRENT_URL` / `_USERNAME` / `_PASSWORD` | Download client | `http://qbittorrent:8080` |

### Ports
- **5000**: web UI, catalog API and the SeerrNG provider API

### Domains
- **External**: https://games.alimunee.com
- **Internal**: http://questarrng:5000

## Dependencies

- **Networks**: `proxy`
- **Storage**: `/storage/data/questarrng/data`, `/storage/Games/pc`, `/storage/media/downloads`
- **External Services**: IGDB (Twitch), Prowlarr, qBittorrent, SeerrNG

## Setup

### 1. Storage
```bash
sudo mkdir -p /storage/data/questarrng/data
sudo chown -R 1000:1000 /storage/data/questarrng/
```

### 2. Deploy
```bash
cd /HOMELAB/services/questarrng
docker compose up -d
```

### 3. Configure
1. https://games.alimunee.com — create the admin account.
2. Settings -> Indexers: sync from Prowlarr (or add indexers by hand).
3. Settings -> Download client: qBittorrent at `http://qbittorrent:8080` with
   the category `questarr`.
4. Settings -> Library root: `/data`.
5. Settings -> API Keys: create a key with **SeerrNG provider only** scope and
   paste it into SeerrNG's QuestarrNG provider entry.

### 4. SeerrNG handshake

SeerrNG's provider entry must point at `http://questarrng:5000`. The two agree on
`requestContractVersion: 2`; a SeerrNG build that speaks an older contract is
refused before any request is dispatched, so a version mismatch looks like
"requests do nothing" rather than an error.

## Usage

- **Discovery** is the catalog browser; **Library** is what is on disk.
- A request moves `accepted → searching → downloading → importing → available`.
  Only `available` means the requester can download it.
- PC variants matter: a request records OS and architecture (`windows/x64`,
  `linux/arm64`). Releases carrying a conflicting explicit marker are skipped,
  which is why some titles never complete — check the variant before retrying.

## Integration

- **SeerrNG** — owns approval, quotas and requester identity; QuestarrNG owns
  acquisition and file streaming.
- **Prowlarr / qBittorrent** — shared with the rest of the *arr stack.
- **ROMarrNG** — sibling, not a dependency: it advertises
  `emulationAcquisition: false` and leaves ROMs to ROMarrNG.

## Troubleshooting

#### Every search fails with "IGDB API credentials not found"
`IGDB_CLIENT_ID` / `IGDB_CLIENT_SECRET` are empty in `.env`. The container stays
healthy with no credentials — the catalog is simply empty.

#### Requests stay `searching` forever
Usually no indexer matched the requested OS/architecture marker. Check the
release list for the same title; if releases exist but carry a different marker,
the variant on the request is the problem.

### Health Check
```bash
docker compose ps
curl -s -o /dev/null -w '%{http_code}\n' http://localhost:5000/api/health
```

## Backup

### Data to Backup
- **Configuration**: `/storage/data/questarrng/data/` — `sqlite.db` plus the
  durable request ledger SeerrNG correlates against.

### Restore Process
1. `docker compose down`
2. Restore `/storage/data/questarrng/data`
3. `docker compose up -d`
4. Confirm SeerrNG can still reconcile in-flight requests (its provider entry
   polls by `externalRequestId`; a lost ledger answers 404 for old requests).
