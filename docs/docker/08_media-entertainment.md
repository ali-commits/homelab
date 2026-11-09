# Media & Entertainment Services

## Overview

Complete media automation, streaming, and library management stack with GPU acceleration.

## Media Automation Stack (*arr Services)

### Core Services
- **Prowlarr** - Indexer manager ([📖](../../services/prowlarr/documentation.md))
- **Radarr** - Movie collection manager ([📖](../../services/radarr/documentation.md))
- **Sonarr** - TV show collection manager ([📖](../../services/sonarr/documentation.md))
- **Bazarr** - Subtitle management ([📖](../../services/bazarr/documentation.md))
- **Seerr** - Media request front-end; answers request.alimunee.com ([📖](../../services/seerr/documentation.md))
- **SeerrNG** - RETIRED, replaced by Seerr; directory and data kept ([📖](../../services/seerrng/documentation.md))

### Download & Processing
- **qBittorrent** - Download client ([📖](../../services/qbit/documentation.md))
- **Qui** - qBittorrent web UI with backups, cross-seed and reverse proxy ([📖](../../services/qui/documentation.md))
- **Flood** - RETIRED, replaced by Qui; directory and data kept ([📖](../../services/flood/documentation.md))
- **Flaresolverr** - Cloudflare bypass service ([📖](../../services/flaresolverr/documentation.md))
- **Seekarr** - polite missing/upgrade search for Sonarr/Radarr ([📖](../../services/seekarr/documentation.md))
- **Recyclarr** - daily TRaSH custom-format sync for Radarr/Sonarr ([📖](../../services/recyclarr/documentation.md))

## Game Library & Acquisition (Cartridge stack)

Emulation and PC-game counterpart to the film/TV stack. ROMs live on their own
btrfs subvolume (`/storage/Games`), deliberately outside every Snapshot config.

- **RomM** - ROM library server; scans `/storage/Games/roms` ([📖](../../services/romm/documentation.md))
- **ROMarrNG** - ROM acquisition: Prowlarr -> qBittorrent -> RomM ([📖](../../services/romarr/documentation.md))
- **QuestarrNG** - PC game catalog (IGDB) and acquisition ([📖](../../services/questarrng/documentation.md))
- **GG Requestz** - Games-only discovery and request portal ([📖](../../services/ggrequestz/documentation.md))

### Request Flow

```
Seerr ──► Radarr / Sonarr (film, TV)
GG Requestz ──► ROMarrNG (ROM requests)
ROMarrNG / QuestarrNG ──► qBittorrent ──► /storage/Games ──► RomM
```

### Game Storage

```
/storage/Games/            → @games subvolume (HDD, no snapshots)
├── roms/<platform>/       → ROM library (RomM scans here, ROMarrNG files here)
├── pc/                    → imported PC games (QuestarrNG)
├── bios/<platform>/       → console BIOS files
├── saves/                 → emulator saves
├── states/                → save states
└── screenshots/           → RomM screenshots
```

## Media Streaming

### Jellyfin - Media Streaming Server
- **Purpose**: Self-hosted media streaming with GPU transcoding
- **Port**: 8096
- **Domain**: tv.alimunee.com
- **GPU**: NVIDIA GTX 1070 (NVENC/NVDEC)
- **Features**: Hardware transcoding, live TV, mobile apps
- **Documentation**: [📖](../../services/jellyfin/documentation.md)

#### GPU Acceleration Features
- **Hardware Transcoding**: H.264, HEVC encoding/decoding
- **Performance**: 3-5x faster than CPU transcoding
- **Concurrent Streams**: Multiple simultaneous transcodes

## Digital Libraries

### Kavita - Comics & Manga Library
- **Purpose**: Digital library for comics, manga, and ebooks
- **Domain**: comics.alimunee.com
- **Formats**: CBZ, CBR, PDF, EPUB
- **Documentation**: [📖](../../services/kavita/documentation.md)

## Media Storage Structure

```
/storage/media/
├── movies/                 → Movie collection (Radarr → Jellyfin)
├── tv/                     → TV show collection (Sonarr → Jellyfin)
├── anime/                  → Anime collection (Sonarr → Jellyfin)
├── books/                  → Book collection (Kavita)
├── comics/                 → Comic collection (Kavita)
├── manga/                  → Manga collection (Kavita)
└── downloads/              → qBittorrent download directory
```

## Media Workflow

### Complete Media Acquisition Flow
```
1. User Request → Seerr
2. Request Approval → Radarr/Sonarr
3. Indexer Search → Prowlarr
4. Download → qBittorrent
5. Processing → Radarr/Sonarr
6. Organization → Media Library
7. Subtitle Download → Bazarr
8. Streaming → Jellyfin
```

## GPU Acceleration

### Jellyfin NVENC Configuration
- **GPU**: NVIDIA GTX 1070 (8GB VRAM)
- **Driver**: NVIDIA 580.95.05 with CUDA 13.0
- **Supported Codecs**: H.264, HEVC hardware encode/decode

### Performance Benefits
- **Transcoding Speed**: 3-5x faster than CPU
- **Power Consumption**: 50% reduction vs CPU transcoding
- **Concurrent Streams**: Up to 6-8 simultaneous transcodes

---

*For detailed service configuration and troubleshooting, refer to individual service documentation and [troubleshooting.md](troubleshooting.md)*

## Quality profiles (2026-11-09)

Radarr and Sonarr now have three shared-purpose profiles:

| Profile | Use | Allowed | Cutoff |
| --- | --- | --- | --- |
| 4K (2160p -> 1080p fallback) | Default for movies and TV | 2160p Bluray/WEB, then 1080p Bluray/WEB/HDTV | WEB 2160p group |
| Full HD (1080p) | When 4K is not wanted | 1080p Bluray/WEB/HDTV | Bluray-1080p |
| Anime (1080p) | Anime series | 1080p Bluray/WEB/HDTV | Bluray-1080p |

Notes:

- Remux qualities are deliberately not allowed. This keeps a 4K movie around 25 GB
  and a 1080p movie around 12 GB instead of 60 GB remuxes.
- HDR is preferred within the same resolution: HDR10 +100, HDR10+ +150,
  Dolby Vision +200, HLG +100. A 4K SDR release still beats a 1080p HDR release.
- Recyclarr now owns the official DV Boost, HDR10+ Boost, HLG, AV1 and Repack/Proper scores; HDR10, DualAudio and Japanese remain manual.
- AV1 has a -50 score. It is not blocked, because it may be the only release, but
  HEVC/H.264 are preferred. The GTX 1070 cannot decode AV1 in hardware.
- Seerr defaults to the 4K profile for Radarr and Sonarr; Sonarr anime defaults
  to Anime (1080p).

## Watched-media cleanup (planned, Maintainerr)

Policy to start with:

- TV season: delete when all episodes are watched, the last play was more than
  60 days ago, and the series has ended. Keep the current season, anything tagged
  keep, and anime by default.
- Movie: delete when watched and the last play was more than 90 days ago, unless
  tagged keep or in a favourites collection.
- Run daily, dry-run for one week, then enable deletion with ntfy notifications.

## TODO: transcoding / codec normalisation

Not installed yet. Tdarr, Unmanic or FileFlows could remux or transcode the
library to HEVC/H.264 for old clients or to remove AV1. This is deliberately
deferred: the library is mostly 1080p and direct-plays, and a full transcode is
days of work with quality loss. Revisit if AV1 playback or very large remuxes
become a real problem.

## Cleanup and maintenance tools (2026-11-09)

- **Cleanuparr** - queue and download cleanup. UI at https://cleanuparr.alimunee.com.
  Start with Dry Run enabled.
- **Maintainerr** - watched-media cleanup at https://maintainerr.alimunee.com,
  protected by Traefik basic auth because it has no built-in login. Policy: 60
  days for ended TV seasons, 90 days for movies, keep tag excluded.
- **qbit_manage** - daily qBittorrent category/tag hygiene. No web UI; dry-run
  mode by default. Logs with: docker logs qbit_manage --tail 100.

## TODO / evaluation (2026-11-09)

- **OmniArr** - https://github.com/WonderAliceUwU/OmniArr. Polished unified
  Jellyfin/Sonarr/Radarr discovery and request UI. Not installed: private
  closed-source project, no license file, no security policy, very new (v1.2.4,
  about 59 GitHub stars, 0 forks, image first published 2026-10-12). If tested,
  run it in a sandbox on a separate data directory, LAN/Tailscale only, and do
  not replace Seerr or expose it publicly until the licence and security posture
  are clear.
