# Snapper Configuration

The system uses Snapper for managing Btrfs snapshots with different configurations for various subvolumes.

## Configuration Files Location
- **Source**: `/HOMELAB/configs/snapper/`
- **System Location**: `/etc/snapper/configs/`

## Snapshot Strategy

The homelab uses Snapper for local snapshot management:

**Local Snapshots (Snapper)**: Provides instant, frequent, on-site snapshots for rapid recovery from common issues like accidental file deletion, configuration errors, or bad software updates. These are not true backups as they reside on the same physical hardware.

**Note**: Off-site backups use Kopia with Backblaze B2; see [off-site backup documentation](08_backups.md).

## Snapshot Configurations Overview

| Subvolume            | Hourly | Daily | Weekly | Monthly | Space Limit | Free Limit |
| -------------------- | ------ | ----- | ------ | ------- | ----------- | ---------- |
| `/` (root)           | 0      | 7     | 0      | 2       | 20%         | 20%        |
| `/storage/data`      | 4      | 7     | 0      | 4       | 20%         | 20%        |
| `/storage/Immich`    | 0 | 7 | 0 | 4 | 25%         | 20%        |
| `/storage/shared`    | 5      | 7     | 4      | 2       | 25%         | 20%        |

> **Note:** Root and data retention tightened in March 2026 after the NVMe storage exhaustion incident. Weekly snapshots removed; root hourly disabled entirely. Other subvolumes (immich, shared) retain original schedule.

## Configuration Details

### Root Filesystem (`/`)
- **Config File**: `/HOMELAB/configs/snapper/root`
- **Key Settings**:
  - Timeline snapshots: Enabled
  - Minimum age: 30 minutes (1800 seconds)
  - Conservative space usage (20% limits)
  - Automatic cleanup enabled

### Data Volumes (immich, data, shared)
- **Config Files**:
  - `/HOMELAB/configs/snapper/immich`
  - `/HOMELAB/configs/snapper/data`
  - `/HOMELAB/configs/snapper/shared`
- **Key Settings**:
  - Higher space limits (25%) for data safety
  - Same retention schedule as root
  - Background comparison enabled
  - ACL synchronization enabled

## Management Commands

### View Snapshots
```bash
# List all configurations
sudo snapper list-configs

# List snapshots for specific config
sudo snapper -c root list
sudo snapper -c immich list
```

### Manual Snapshots
```bash
# Create manual snapshot
sudo snapper -c root create --description "Before system update"
sudo snapper -c immich create --description "Before app update"
```

### Cleanup
```bash
# Manual cleanup
sudo snapper -c root cleanup number
sudo snapper -c immich cleanup timeline
```

## Common Settings for All Configs
- ✅ Timeline creation enabled
- ✅ Timeline cleanup enabled
- ✅ Background comparison enabled
- ✅ ACL synchronization enabled
- ✅ Number-based cleanup (10 snapshot limit)
- ✅ Empty pre/post snapshot scripts

## GRUB Boot Menu Integration

### grub-btrfs
The system uses [grub-btrfs](https://github.com/Antynea/grub-btrfs) to add btrfs snapshots to the GRUB boot menu, allowing boot into previous system states.

### Installation (Fedora-specific)
grub-btrfs was installed from source with Fedora-specific path adjustments:
```bash
# Clone and install
git clone https://github.com/Antynea/grub-btrfs.git /tmp/grub-btrfs
sudo make -C /tmp/grub-btrfs install

# Fedora path fixes applied:
# - /etc/default/grub-btrfs/config: GRUB_BTRFS_GRUB_DIRNAME="/boot/grub2"
# - /etc/grub.d/41_snapshots-btrfs: s|/boot/grub/|/boot/grub2/|g
# - Symlink: /usr/bin/grub-script-check → /usr/bin/grub2-script-check
```

### Configuration
- **Config file**: `/etc/default/grub-btrfs/config`
- **GRUB script**: `/etc/grub.d/41_snapshots-btrfs`
- **Auto-update service**: `grub-btrfsd.service` (enabled)

### Usage
After any snapshot changes, the GRUB menu is automatically updated. Manual regeneration:
```bash
sudo grub2-mkconfig -o /boot/grub2/grub.cfg
```

### Booting from Snapshot
1. Reboot the system
2. In GRUB menu, select "Fedora Linux snapshots"
3. Choose the desired snapshot date/time
4. System boots in read-only mode from that snapshot

## Immich snapshot location — 2026-11-07

Snapper config `immich` still uses `SUBVOLUME="/storage/Immich"`, now backed by NVMe `@immich`. Snapshot numbers, dates, descriptions, and read-only snapshot data were preserved. The installed retention settings were retained (0 hourly, 7 daily, 0 weekly, 4 monthly, 0 yearly); creation and cleanup timers are active. The original HDD history remains offline.
