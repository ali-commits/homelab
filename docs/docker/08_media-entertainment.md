# Media & Entertainment Services

## Overview

Complete media automation, streaming, and library management stack with GPU acceleration.

## Media Automation Stack (*arr Services)

### Core Services
- **Prowlarr** - Indexer manager ([📖](../../services/prowlarr/documentation.md))
- **Radarr** - Movie collection manager ([📖](../../services/radarr/documentation.md))
- **Sonarr** - TV show collection manager ([📖](../../services/sonarr/documentation.md))
- **Bazarr** - Subtitle management ([📖](../../services/bazarr/documentation.md))
- **Seerr** - RETIRED, replaced by SeerrNG; directory and data kept ([📖](../../services/seerr/documentation.md))
- **SeerrNG** - Media, ROM and game request front-end ([📖](../../services/seerrng/documentation.md))

### Download & Processing
- **qBittorrent** - Download client ([📖](../../services/qbit/documentation.md))
- **Flood** - Modern qBittorrent web UI ([📖](../../services/flood/documentation.md))
- **Flaresolverr** - Cloudflare bypass service ([📖](../../services/flaresolverr/documentation.md))

## Game Library & Acquisition (Cartridge stack)

Emulation and PC-game counterpart to the film/TV stack. ROMs live on their own
btrfs subvolume (`/storage/Games`), deliberately outside every Snapshot config.

- **RomM** - ROM library server; scans `/storage/Games/roms` ([📖](../../services/romm/documentation.md))
- **ROMarrNG** - ROM acquisition: Prowlarr -> qBittorrent -> RomM ([📖](../../services/romarr/documentation.md))
- **QuestarrNG** - PC game catalog (IGDB) and acquisition ([📖](../../services/questarrng/documentation.md))
- **GG Requestz** - Games-only discovery and request portal ([📖](../../services/ggrequestz/documentation.md))

### Request Flow

```
SeerrNG ──► ROMarrNG  (Retro / ROM platforms)
        └─► QuestarrNG (Modern / PC variants)
GG Requestz ──(webhook, on approval)──► ROMarrNG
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
