# Seerr - media request front-end

**Status**: Active. Answers request.alimunee.com. SeerrNG is retired; its data
is kept at /storage/data/seerrng/config. Seerr's own data is at
/storage/data/jellyseerr.

**Version**: 3.5.1 (ghcr.io/seerr-team/seerr:latest)

**Default quality**: Radarr and Sonarr both default to
4K (2160p -> 1080p fallback); Sonarr anime uses Anime (1080p).

**Purpose**: Media request and discovery platform (unified replacement for Overseerr/Jellyseerr)

| Configuration Setting | Value                              |
| --------------------- | ---------------------------------- |
| Image                 | `ghcr.io/seerr-team/seerr:latest` |
| Data Location         | `/storage/data/jellyseerr`        |
| Port                  | `5055`                             |

**Configuration Details**:

| Configuration   | Details                                             |
|-----------------|-----------------------------------------------------|
| External Access | request.alimunee.com                                |
| Cookie Domain   | Not explicitly configured                           |
| TLS             | Disabled internally (handled by Cloudflare)         |
| User            | `node` (UID 1000, non-root — no PUID/PGID needed)  |

**Migration Notes**:

Migrated from `fallenbagel/jellyseerr:latest`. Data location kept at `/storage/data/jellyseerr` — seerr auto-migrates existing data on first startup. Before starting, permissions were fixed with:

```bash
docker run --rm -v /storage/data/jellyseerr:/data alpine chown -R 1000:1000 /data
```

**2026-11-09**: SeerrNG was retired and this Seerr instance was restored. SeerrNG's
data remains at /storage/data/seerrng/config. Requests created in SeerrNG after the
original migration are not in this Seerr database.
