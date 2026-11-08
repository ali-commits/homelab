# Maintainerr

**Purpose**: Watched-media cleanup for Jellyfin, Radarr and Sonarr.

| Setting | Value |
| --- | --- |
| Image | ghcr.io/maintainerr/maintainerr:latest |
| Data | /storage/data/maintainerr |
| Port | 6246 |
| Network | proxy |
| Access | https://maintainerr.alimunee.com (Traefik basic auth) |

Maintainerr has **no built-in login**, so it is published through Traefik with
HTTP basic auth. The basic-auth username is ali; the password is kept out of
this repository. It is also reachable on the LAN at http://192.168.1.2:6246.

## First setup

1. Open http://192.168.1.2:6246.
2. Connect Jellyfin (http://jellyfin:8096 plus an API key).
3. Connect Radarr (http://radarr:7878) and Sonarr (http://sonarr:8989) with
   their API keys.
4. Create the cleanup rule(s) using the policy below.

## Cleanup policy

- TV season: all episodes watched, last play more than 60 days ago, series ended.
  Keep the current season, anything tagged keep, and anime by default.
- Movie: watched, last play more than 90 days ago, unless tagged keep or in a
  favourites collection.
- Run daily, dry-run for one week, then enable deletion with ntfy notifications.

## Operations

    cd /HOMELAB/services/maintainerr
    docker compose logs -f
    docker compose restart

Data and rules live in /storage/data/maintainerr (SQLite).
