# Recyclarr

**Purpose**: Keep Radarr and Sonarr custom-format scores in sync with the TRaSH Guides.

| Setting | Value |
| --- | --- |
| Image | ghcr.io/recyclarr/recyclarr:8 |
| Config | /HOMELAB/services/recyclarr/recyclarr.yml |
| State | /storage/data/recyclarr |
| Network | proxy |
| Schedule | daily at 04:00 via recyclarr-sync.timer |

## What it manages

Recyclarr creates and scores these official TRaSH custom formats:

- DV Boost
- HDR10+ Boost
- HLG
- AV1
- Repack/Proper

Scores are applied to the existing profiles by name:

- Radarr: 4K (2160p -> 1080p fallback), Full HD (1080p)
- Sonarr: 4K (2160p -> 1080p fallback), Full HD (1080p), Anime (1080p)

The manually created HDR10, DualAudio and Japanese formats are intentionally left
unmanaged. delete_old_custom_formats is false, so manual formats are not removed.

## Commands

    cd /HOMELAB/services/recyclarr
    docker compose run --rm recyclarr sync --preview
    docker compose run --rm recyclarr sync

The API keys live in .env, which is gitignored. The systemd units are
configs/systemd/recyclarr-sync.service and recyclarr-sync.timer.

## Change history

2026-11-09: installed and first sync completed. Five official custom formats were
created in each app and existing profile scores were updated. Database backups
from before the change are under /storage/data/radarr and /storage/data/sonarr
with the suffix bak-recyclarr-20261109-100925.
