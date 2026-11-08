# Sonarr

**Purpose**: Automated TV show and anime collection manager

| Configuration Setting | Value                       |
| --------------------- | --------------------------- |
| Image                 | `linuxserver/sonarr:latest` |
| Data Location         | `/storage/data/sonarr`      |
| Media Paths - TV      | `/tv`                       |
| Media Paths - Anime   | `/anime`                    |
| Downloads Path        | `/downloads`                |
| Port                  | `8989`                      |

**Configuration Details**:

| Configuration     | Details                               |
|-------------------|---------------------------------------|
| External Access   | sonarr.alimunee.com                   |
| Cookie Domain     | Not explicitly configured             |
| TLS               | Disabled internally (handled by Cloudflare) |
| Bootstrap Admin   | Not applicable                                |

## Quality profiles (2026-11-09)

| Profile | ID | Use |
| --- | --- | --- |
| 4K (2160p -> 1080p fallback) | 7 | Default in Seerr |
| Full HD (1080p) | 8 | When 4K is not wanted |
| Anime (1080p) | 9 | Seerr anime default |

- Remux qualities are not allowed: 4K episodes max about 8 GB, 1080p max about 4 GB.
- Anime profile prefers Dual Audio (+100) and Japanese audio (+50); AV1 is -50.
- qBittorrent category is tv-sonarr, saving under /downloads/tv-sonarr.
- Container healthcheck calls /ping every 30 seconds.
- Allowed Hosts is set.
