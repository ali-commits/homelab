# Radarr

**Purpose**: Automated movie collection manager and downloader

📖 **For notification setup, see [System Notifications Guide](/HOMELAB/docs/system/09_notifications.md#media-stack-notifications)**

| Configuration Setting | Value                       |
| --------------------- | --------------------------- |
| Image                 | `linuxserver/radarr:latest` |
| Data Location         | `/storage/data/radarr`      |
| Media Path            | `/storage/media/movies`     |
| Downloads Path        | `/storage/media/downloads`  |
| Port                  | `7878`                      |
| Notification Topic    | `media`                     |

**Configuration Details**:

| Configuration     | Details                               |
|-------------------|---------------------------------------|
| External Access   | radarr.alimunee.com                   |
| Cookie Domain     | Not explicitly configured             |
| TLS               | Disabled internally (handled by Cloudflare) |
| Bootstrap Admin   | Not applicable                                |

## Quality profiles (2026-11-09)

| Profile | ID | Use |
| --- | --- | --- |
| 4K (2160p -> 1080p fallback) | 7 | Default in Seerr |
| Full HD (1080p) | 8 | When 4K is not wanted |

- Remux qualities are not allowed: 4K movies max about 25 GB, 1080p max about 12 GB.
- HDR10/HDR10+/Dolby Vision/HLG are scored positively. AV1 is -50 but still allowed.
- qBittorrent category is radarr, saving under /downloads/radarr.
- Container healthcheck calls /ping every 30 seconds.
- Allowed Hosts is set; authentication is Forms.
