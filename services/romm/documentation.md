# RomM - ROM library server

## Purpose

RomM is the library of record for the Cartridge game stack. It scans
`/storage/Games/roms`, identifies ROMs by hash, fetches artwork and metadata,
and serves browsing, saves and emulation routes in the browser. ROMarrNG files
new acquisitions into the same tree, and both GG Requestz and SeerrNG read it
to answer "do I already own this?".

## Configuration

| Image | `rommapp/romm:latest` |
| Data | `/storage/data/romm/` (config, resources, assets, redis) |
| Library | `/storage/Games` (`@games` subvolume on the HDD) |
| Port | `8080` |

### Environment Variables

| Variable | Description | Required |
| -------- | ----------- | -------- |
| `ROMM_AUTH_SECRET_KEY` | JWT signing key. Without it RomM refuses to start. | Yes |
| `DB_HOST` / `DB_NAME` / `DB_USER` / `DB_PASSWD` | MariaDB connection (`romm-db`) | Yes |
| `IGDB_CLIENT_ID` / `IGDB_CLIENT_SECRET` | IGDB metadata and covers (Twitch app credentials) | Recommended |
| `SCREENSCRAPER_USER` / `SCREENSCRAPER_PASSWORD` | ScreenScraper metadata provider | Optional |
| `HASHEOUS_API_ENABLED` | Hash-based identification for unknown ROMs | Yes (`true`) |
| `SCAN_WORKERS` | Parallel ROM scanning | `4` |

### Ports
- **8080**: web UI and API

### Domains
- **External**: https://rom.alimunee.com
- **Internal**: http://romm:8080

## Dependencies

- **Networks**: `proxy` (Traefik), `romm_internal` (database isolation)
- **Storage**: `/storage/Games` (library), `/storage/data/romm` (state), `/storage/data/romm-db` (MariaDB)
- **External Services**: none

## Setup

### 1. Storage

`/storage/Games` is its own btrfs subvolume (`@games`) on the HDD, added to
`/etc/fstab`, and deliberately outside every Snapper config: game libraries are
bulk data that must not consume snapshot space.

```bash
sudo btrfs subvolume create /storage/Games   # already done; see 02_storage-volumes.md
sudo chown -R 1000:1000 /storage/Games
mkdir -p /storage/Games/{roms,bios,saves,states,screenshots}
```

### 2. Deploy

```bash
cd /HOMELAB/services/romm
docker compose up -d
```

### 3. First run

1. Open https://rom.alimunee.com and complete the wizard — the **first account
   created becomes the admin**.
2. Add the metadata providers (IGDB, optional ScreenScraper) under
   Settings -> Metadata.
3. Create the service accounts other apps use:
   - `romarr` — used by ROMarrNG to file ROMs and read the library.
   - `ggrequestz` — used by GG Requestz for library cross-reference (needs
     `roms.read`), then mint a Client API Token for it.
4. Point Settings -> Library to `/romm/library/roms` and start a scan.

## Usage

- Drop ROMs into `/storage/Games/roms/<platform>/` and rescan; RomM sorts by
  hash, not by folder, so a wrong folder is cosmetic rather than fatal.
- BIOS files belong in `/storage/Games/bios/<platform>/` — without them the
  emulator routes fail while the library itself looks complete.
- Saves and states live in `/storage/Games/saves` and `/storage/Games/states`,
  which is why the library mount is the whole `@games` subvolume and not just
  `roms/`.

## Integration

- **ROMarrNG** reads and writes the library (`LIBRARY_KIND=romm`,
  `LIBRARY_URL=http://romm:8080`) — the account must exist in RomM first, or
  every call returns 401.
- **GG Requestz** cross-references requests against RomM
  (`LIBRARY_URL=http://romm:8080`) so users see "already in library".
- **SeerrNG** offers ROM requests through ROMarrNG, which checks this library.

## Troubleshooting

#### `romarr` logs "romm auth failed with status 401"
The RomM account does not exist yet. Create `romarr` in the RomM admin UI with
library read access, then restart ROMarrNG. RomM answers 401 for a missing user
and for a wrong password alike.

#### Library shows fewer ROMs than disks contain
Check the scan completed and the platform folders are inside `roms/`. RomM only
scans `/romm/library/roms`; anything dropped directly under `/storage/Games`
is invisible to it.

### Health Check
```bash
docker compose ps
docker exec romm python -c "import urllib.request;print(urllib.request.urlopen('http://localhost:8080/api/heartbeat').status)"
```

## Backup

`/storage/data/romm` (config, resources, assets) and the `romm-db` MariaDB dump
are inside the Snapper/Kopia scope for `/storage/data`. The library itself is
not backed up — it is re-downloadable bulk data.

### Restore
1. `docker compose down`
2. Restore `/storage/data/romm` and `/storage/data/romm-db`
3. `docker compose up -d`, then confirm romM lists the same ROM count as before.
