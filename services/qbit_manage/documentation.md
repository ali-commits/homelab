# qbit_manage

**Purpose**: Daily qBittorrent category, tag and hardlink hygiene.

| Setting | Value |
| --- | --- |
| Image | ghcr.io/stuffanthings/qbit_manage:latest |
| Data | /storage/data/qbit_manage |
| Downloads | /storage/media/downloads mounted at /downloads |
| qBittorrent backup | /storage/data/qbittorrent/qBittorrent/BT_backup mounted read-only |
| Schedule | daily, 1440 minutes |
| Mode | dry-run |

There is no web UI in this deployment. Check the log with:

    docker logs qbit_manage --tail 100

## Configuration

- /storage/data/qbit_manage/config.yml - commands, qBittorrent connection,
  category paths, tracker tags.
- /HOMELAB/services/qbit_manage/.env - QBIT_USER and QBIT_PASS.

Current commands are cat_update and tag_update, with dry_run: True.
To allow changes after reviewing the dry-run output, set commands.dry_run to
False in config.yml and restart the container.

When the qBittorrent password changes, update QBIT_PASS in the service .env
and restart qbit_manage.
