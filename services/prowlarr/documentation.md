# Prowlarr

**Purpose**: Indexer manager/proxy for \*arr stack

| Configuration Setting | Value                         |
| --------------------- | ----------------------------- |
| Image                 | `linuxserver/prowlarr:latest` |
| Data Location         | `/storage/data/prowlarr `     |
| Port                  | `9696`                        |

**Configuration Details**:

| Configuration     | Details                               |
|-------------------|---------------------------------------|
| External Access   | prowlarr.alimunee.com                 |
| Cookie Domain     | Not explicitly configured             |
| TLS               | Disabled internally (handled by Cloudflare) |
| Bootstrap Admin   | Not applicable                                |

**Connected Services**:

| Service      | Connection          |
| ------------ | ------------------- |
| Radarr       | `radarr:7878`       |
| Sonarr       | `sonarr:8989`       |
| FlareSolverr | `flaresolverr:8191` |
| NTFY         | `http://ntfy`       |
| qBittorrent  | `qbittorrent:8080`  |

## Current setup (2026-11-09)

- 14 indexers remain after cleanup; six dead ones and two without definitions
  were removed.
- 1337x was added on 2026-11-09. Prowlarr proxy assignment is tag-scoped: the
  FlareSolverr proxy carries the flaresolverr tag (tag 2), and 1337x carries the
  same tag, so its requests go through FlareSolverr. This clears the Cloudflare
  block that rejects anonymous requests.
- LimeTorrents was added on 2026-11-09 and syncs to Sonarr. Radarr rejects it
  because it returns no results in Radarr's movie categories.
- Anidex refused connections. TorrentGalaxy, BT4G and TokyoTosho are not in the
  current Prowlarr schema.
- FlareSolverr is called internally at http://flaresolverr:8191. Its public
  hostname is disabled.
- Allowed Hosts is set; authentication is Forms.
- Container healthcheck calls /ping every 30 seconds.
- The webhook notification target is still failing and needs repair.
