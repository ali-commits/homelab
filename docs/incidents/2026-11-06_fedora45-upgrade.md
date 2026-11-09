RedRipper — Fedora 45 upgrade result
Verified on 6 November 2026 (Asia/Kuala_Lumpur).

RESULT
Fedora Server 44 was upgraded to Fedora Server 45.
Running kernel: 7.2.15-300.fc45.x86_64.
Fedora release package: fedora-release-server-45-14.noarch.
DNF transaction 474 reports Status: Ok; package consistency checks passed.
A second, normal restart verified automatic service recovery.

SERVICE CHECKS
- All 53 always-on containers running with no unhealthy or starting entries.
- NVIDIA GTX 1070 driver 580.196.07 works on the host and inside both
  Jellyfin and Immich machine-learning containers.
- SSH works through LAN and Tailscale. Tailscale reports no health warnings.
- Ethernet negotiated 1 Gbps full duplex; router pings passed without loss.
- AdGuard DNS answers queries; chrony is synchronized.
- No failed systemd units. The system reports running.
- Backup, snapshot, scrub and automatic-update timers remain enabled.
- 48 public service endpoints checked. Sonarr and Stirling PDF correctly
  require authentication. An initial AFFiNE startup response was retried
  successfully after warming up.
- All 15 active Uptime Kuma monitors are up, including the Media overview.

STARTUP REPAIRS
The first Fedora 45 boot built the new NVIDIA module after Docker had
already attempted to start GPU services. The host driver build succeeded,
but Jellyfin and Immich needed starting again. Added native systemd ordering:
  /etc/systemd/system/docker.service.d/50-redripper-nvidia.conf
  /etc/systemd/system/nvidia-persistenced.service.d/50-redripper-akmods.conf
Source copies are in /HOMELAB/configs/systemd/.

A verification restart confirmed this order:
  akmods finished at boot +15.50 seconds;
  nvidia-persistenced started at +15.55 seconds;
  Docker started after that, at approximately +19.89 seconds.
GPU services then recovered automatically.

MinIO's always-on configuration still had restart=no. Changed both the live
container policy and /HOMELAB/services/lobe-chat/compose.yml to unless-stopped.
The verification restart confirmed automatic startup.

DEPENDENCY REPAIRS
Old Node.js packages left from Fedora 43 caused dependency/file conflicts.
Migrated them to supported Node.js 22 packages before staging the upgrade.
The Fedora/RPM Fusion codec mismatch is resolved: libheif and
libheif-freeworld are both 1.23.7-1.fc45.

RECOVERY MATERIAL RETAINED
- Pre-upgrade root snapshot: Snapper root 5130.
- Pre-upgrade data snapshot: Snapper data 5363.
- Verified Fedora 45 root snapshot: Snapper root 5132.
- Private recovery archive and seven verified logical database dumps:
  /storage/data/system-backups/fedora45-20261106-115055/
- Pre-upgrade recovery data copied off-site with Kopia. The latest data
  snapshot used for that check was 2e8862f11823095e676a0a588cc4d0ab,
  with zero failed files. The complete backup job finished successfully
  before the upgrade restart.
- Post-upgrade configuration archive:
  /storage/data/system-backups/fedora45-20261106-115055/post-upgrade/configuration.tar.gz
  This new archive is inside the normal nightly backup target.
- Previous Fedora 44 kernels 7.2.14 and 7.2.15 remain installed.
- Startup-fix backup: /var/backups/fedora45-startup-fixes-20261106/.

LIMITS
Availability and startup were tested; full authenticated user workflows and
fresh transcoding/inference jobs were not run. The earlier HDD pending-sector
warning is separate from the OS upgrade and was not repaired by it.
Router settings were not changed. No Git commit was made; existing user
edits and previous maintenance changes were preserved.

Recorded: 2026-11-06T13:00:56+08:00
