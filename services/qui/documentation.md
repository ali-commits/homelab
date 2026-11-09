# Qui - qBittorrent web UI

**Purpose**: Web UI and management layer for qBittorrent, replacing Flood.

| Setting | Value |
| --- | --- |
| Image | ghcr.io/autobrr/qui:latest |
| Data | /storage/data/qui |
| Port | 7476 |
| Network | proxy |
| Access | https://qui.alimunee.com |
| Version | v1.35.0 at install time |

## What it does here

- Connects to qBittorrent at http://qbittorrent:8080.
- Replaces Flood at the web UI layer.
- Mounts /storage/media/downloads as /downloads and qBittorrent's
  BT_backup directory read-only for local filesystem features.
- Uses local filesystem access because Qui and qBittorrent see the same
  /downloads path.

## Auth

Qui has its own admin account. The admin username is ali; the password is kept
out of this repository. OIDC through Zitadel is supported but not enabled yet:
set QUI__OIDC_ENABLED and the issuer/client/redirect values, then disable the
built-in login.

## Not enabled yet

- OIDC SSO via Zitadel.
- Qui's reverse proxy for Sonarr and Radarr. Once enabled, Sonarr/Radarr can
  reach qBittorrent through Qui using client API keys, and the qBittorrent WebUI
  can be closed to the internet.
- Destructive automations. Run them in dry-run first.

## Operations

    cd /HOMELAB/services/qui
    docker compose logs -f
    docker compose restart

Data lives in /storage/data/qui (SQLite plus backups by default).
