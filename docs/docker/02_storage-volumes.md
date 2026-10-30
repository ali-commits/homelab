# Storage & Volume

## Overview

Core storage architecture using Btrfs filesystem with Docker volumes for persistent data management across all homelab services.

## Storage Architecture

### Host Storage Structure
```
/storage/
├── data/               → System & service data (NVMe SSD)
│   ├── jellyfin/      → Jellyfin config & metadata
│   ├── immich/        → Immich ML models & cache
│   ├── arcane/        → Arcane management data
│   ├── karakeep/      → Karakeep data & search index
│   ├── forgejo/       → Git repositories, Postgres, runner state, dumps
│   ├── tuwunel/       → Matrix homeserver database (media lives on /storage/media)
│   ├── paperless-ngx/ → Paperless config & database
│   ├── stirling-pdf/  → PDF processing config
│   ├── kavita/        → Digital library config
│   └── [services]/    → Individual service data
├── media/             → Media library (HDD)
│   ├── movies/        → Movie collection
│   ├── tv/            → TV show collection
│   ├── anime/         → Anime collection
│   ├── books/         → Book collection (Kavita)
│   ├── comics/        → Comic collection (Kavita)
│   ├── manga/         → Manga collection (Kavita)
│   └── downloads/     → qBittorrent downloads
├── Games/             → Game library, @games subvolume (HDD, no snapshots)
│   ├── roms/          → ROM library (RomM, ROMarrNG)
│   ├── pc/            → Imported PC games (QuestarrNG)
│   ├── bios/          → Console BIOS files
│   ├── saves/ states/ screenshots/
├── Immich/            → Photo storage (HDD)
│   └── uploads/       → Photo & video uploads
└── shared/            → Shared between services (HDD)
```

## Volume Mapping Strategy

### Storage Tiers
| Volume Type          | Host Path                  | Storage Type | Purpose                           |
| -------------------- | -------------------------- | ------------ | --------------------------------- |
| **System Data**      | `/storage/data/service`    | NVMe SSD     | Service configuration & databases |
| **Media Files**      | `/storage/media/*`         | HDD          | Media library storage             |
| **Photo Storage**    | `/storage/Immich/*`        | HDD          | Photo & video uploads             |
| **Game Library**     | `/storage/Games/*`         | HDD          | ROMs, PC games, BIOS, saves (no snapshots) |
| **Cloud Storage**    | `/storage/data/opencloud`  | NVMe SSD     | OpenCloud config, data & files    |
| **Document Storage** | `/storage/data/paperless`  | NVMe SSD     | Document archive (paperless-ngx)  |
| **Shared Data**      | `/storage/shared/*`        | HDD          | Cross-service data                |

### Common Volume Patterns
| Container Path                | Purpose                   | Example Host Path              |
| ----------------------------- | ------------------------- | ------------------------------ |
| `/config`                     | Service configuration     | `/storage/data/service/config` |
| `/data`                       | Application data          | `/storage/data/service/data`   |
| `/app/data`                   | Application-specific data | `/storage/data/service/data`   |
| `/var/lib/[database]`         | Database files            | `/storage/data/service/db`     |
| `/movies`, `/tv`, `/anime`    | Media library             | `/storage/media/movies`, etc.  |
| `/books`, `/comics`, `/manga` | Digital library           | `/storage/media/books`, etc.   |

## Database Storage

### Database Storage Locations

| Service           | Database Type         | Storage Location                   |
| ----------------- | --------------------- | ---------------------------------- |
| **Immich**        | PostgreSQL (pgvector) | `/storage/data/immich/database`    |
| **Paperless-ngx** | PostgreSQL            | `/storage/data/paperless-ngx/db`   |
| **Zitadel**       | PostgreSQL            | `/storage/data/zitadel/zitadel-db` |
| **Karakeep**      | PostgreSQL            | `/storage/data/karakeep/db`        |
| **Infisical**     | PostgreSQL            | `/storage/data/infisical/db`       |
| **N8N**           | PostgreSQL            | `/storage/data/n8n/db`             |
| **AFFiNE**        | PostgreSQL (pgvector) | `/storage/data/affine/postgres`    |
| **Linkwarden**    | PostgreSQL            | `/storage/data/linkwarden/db`      |
| **Forgejo**       | PostgreSQL            | `/storage/data/forgejo/db`         |

### Database Volume Configuration
```yaml
# PostgreSQL example
volumes:
  - /storage/data/[service]/db:/var/lib/postgresql/data

```

## Service-Specific Storage

### Media Services
```yaml
# Jellyfin
volumes:
  - /storage/data/jellyfin:/config
  - /storage/media/movies:/movies:ro
  - /storage/media/tv:/tv:ro
  - /storage/media/anime:/anime:ro

# *arr Services (Radarr, Sonarr)
volumes:
  - /storage/data/[service]:/config
  - /storage/media:/media

# qBittorrent
volumes:
  - /storage/data/qbit:/config
  - /storage/media/downloads:/downloads
```

### Productivity Services
```yaml
# Paperless-ngx
volumes:
  - /storage/data/paperless-ngx/data:/usr/src/paperless/data
  - /storage/data/paperless-ngx/media:/usr/src/paperless/media
  - /storage/data/paperless-ngx/consume:/usr/src/paperless/consume
  - /storage/data/paperless-ngx/export:/usr/src/paperless/export

# Syncthing
volumes:
  - /storage/data/syncthing/config:/var/syncthing/config
  - /storage/data/syncthing/data:/var/syncthing/data
```

### AI/ML Services
```yaml
# Immich
volumes:
  - /storage/Immich/uploads:/data
  - /storage/data/immich/model-cache:/cache

# Karakeep
volumes:
  - /storage/data/karakeep:/app/data

# Paperless-GPT
volumes:
  - /storage/data/paperless-gpt/prompts:/app/prompts
  - /storage/data/paperless-gpt/pdf:/app/pdf
```

## Filesystem Configuration

### Btrfs Features
- **Compression**: Transparent compression (zstd) for space efficiency
- **Snapshots**: Automated snapshots via Snapper for data protection
- **Subvolumes**: Separate subvolumes for different data types
- **RAID**: No RAID (single disk setup)

### Storage Performance
- **NVMe SSD**: `/storage/data/` - High-performance storage for databases and configs
- **HDD**: `/storage/media/`, etc. - Large capacity for media and documents
- **Compression**: Reduces storage usage by 20-40% depending on data type

### Permissions Management
```bash
# Standard ownership for most services
sudo chown -R 1000:1000 /storage/data/[service]/

# Media files (readable by media services)
sudo chown -R 1000:1000 /storage/media/

# Specific service permissions
# PostgreSQL/Database permissions
sudo chown -R 999:999 /storage/data/[service]/db/
```

## Backup Strategy

### Data Classification
| Data Type         | Backup Priority | Backup Method                 | Retention |
| ----------------- | --------------- | ----------------------------- | --------- |
| **Databases**     | Critical        | Daily dumps + Btrfs snapshots | 30 days   |
| **Configuration** | High            | Weekly tar archives           | 90 days   |
| **Media Files**   | Medium          | Periodic rsync to external    | 1 year    |
| **Cache/Temp**    | Low             | No backup                     | -         |

### Backup Locations
```bash
# Kopia snapshots /storage/data and /storage/Immich to Backblaze B2 nightly
# (configs/scripts/kopia-backup.sh, 10 daily / 4 weekly / 3 monthly retained).
# Per-service logical dumps sit beside their own data, so they ride that job:
/storage/data/<service>/dumps/          # e.g. /storage/data/forgejo/dumps/

# Btrfs snapshots of / and /storage
/.snapshots/
```

## Volume Management

### Creating Storage Directories
```bash
# Create service data directories
sudo mkdir -p /storage/data/[service]/{config,data,db}

# Create media directories
sudo mkdir -p /storage/media/{movies,tv,anime,books,comics,manga,downloads}

# Set proper ownership
sudo chown -R 1000:1000 /storage/data/[service]/
sudo chown -R 1000:1000 /storage/media/
```

### Volume Cleanup
```bash
# Remove unused volumes
docker volume prune

# Check volume usage
docker system df -v

# Remove specific volumes (when service is down)
docker volume rm [service]_[volume_name]
```

### Storage Monitoring
```bash
# Check storage usage
df -h /storage/

# Btrfs filesystem usage
sudo btrfs fi usage /storage/

# Service-specific usage
du -sh /storage/data/*/
du -sh /storage/media/*/
```

## Troubleshooting Storage Issues

### Common Issues
| Issue                   | Diagnosis                         | Solution                                  |
| ----------------------- | --------------------------------- | ----------------------------------------- |
| **Permission denied**   | `ls -la /storage/data/[service]/` | Fix ownership: `chown -R 1000:1000 /path` |
| **Disk full**           | `df -h /storage/`                 | Clean up old data, expand storage         |
| **Database corruption** | Check database logs               | Restore from backup                       |
| **Slow performance**    | `iotop`, `btrfs fi usage`         | Check disk I/O, defragment if needed      |

### Diagnostic Commands
```bash
# Storage health
df -h /storage/
sudo btrfs fi show
sudo btrfs fi usage /storage/

# Permission check
ls -la /storage/data/[service]/

# Volume inspection
docker volume ls
docker volume inspect [volume_name]

# Service storage usage
docker exec [service] df -h
```

---

*For service-specific storage configuration, refer to individual service documentation in `/services/[service-name]/documentation.md`*
