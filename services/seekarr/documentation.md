# Seekarr - missing-media search

**Purpose**: Politely search Sonarr and Radarr for missing media and
cutoff-unmet items.

Seekarr is the actively maintained fork of Huntarr. The original Huntarr project
was abandoned and later versions introduced telemetry and security concerns, so
this deployment uses Seekarr instead. It keeps the same 9705 web UI and feature
set.

| Setting | Value |
| --- | --- |
| Image | ghcr.io/diybits/seekarr:latest |
| Data | /storage/data/seekarr |
| Port | 9705 |
| Network | proxy |
| Access | https://huntarr.alimunee.com |
| Admin | ali (password not stored in this repository) |

## Current configuration

- Sonarr: http://sonarr:8989, 1 missing episode per cycle, 30-minute sleep,
  hourly cap 10, monitored only, skip future episodes.
- Radarr: http://radarr:7878, 1 missing movie per cycle, 30-minute sleep,
  hourly cap 10, monitored only, skip future releases.

The first run found 381 missing Sonarr episodes and triggered one search for
Beast Games S01E09 and one for Madagascar (2005). This is intentionally slow so
1337x and FlareSolverr do not get hammered.

## Operations

    docker logs seekarr --tail 100
    cd /HOMELAB/services/seekarr && docker compose restart

Settings can also be changed in the web UI at https://huntarr.alimunee.com.
