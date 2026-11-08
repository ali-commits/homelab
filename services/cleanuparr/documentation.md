# Cleanuparr

**Purpose**: Queue and download cleanup for the *arr stack and qBittorrent.

| Setting | Value |
| --- | --- |
| Image | ghcr.io/cleanuparr/cleanuparr:latest |
| Data | /storage/data/cleanuparr |
| Downloads | /storage/media/downloads mounted at /downloads |
| Port | 11011 |
| Network | proxy |
| Access | https://cleanuparr.alimunee.com |

Cleanuparr has built-in authentication. Create the admin account on first visit.
It does not expose the download directory through the web UI; the mount is for
cleanup operations.

## First setup

1. Open https://cleanuparr.alimunee.com and create the admin account.
2. Add qBittorrent (http://qbittorrent:8080).
3. Add Radarr (http://radarr:7878) and Sonarr (http://sonarr:8989).
4. Enable **Dry Run** in Settings > General and let it run for a few days before
   enabling live deletions.

## Operations

    cd /HOMELAB/services/cleanuparr
    docker compose logs -f
    docker compose restart

Data lives in /storage/data/cleanuparr.
