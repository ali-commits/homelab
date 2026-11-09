Immich full-subvolume migration to NVMe — 7 November 2026

RESULT
The active /storage/Immich mount is now NVMe subvolume @immich on
/dev/nvme0n1p2, filesystem UUID cfe839e4-9e04-499f-afab-d4a502232a7a.
The path stays /storage/Immich, so the app's /data bind mount, Snapper
configuration name, and Kopia source identity remain stable.

The entire current library and all 13 existing historical Snapper snapshots
were transferred. The original HDD @immich subvolume and all its original
snapshots remain intact, unmounted as the active library. Temporary staging
mounts were removed; no original HDD files or snapshots were deleted.

VERIFICATION
- All 18,282 live originals matched their SHA-1 checksums
  stored in Immich's database: 161,865,317,479 bytes checked
  directly on NVMe. This includes the live photo and video originals.
- Final metadata comparison was empty after the final sync.
- All 50,583 registered thumbnail/preview/sidecar/encoded-video
  paths existed on the new copy; no pre-existing missing derivatives found.
- Database asset count stayed 18,305 before and after.
- Container /data device and inode matched the NVMe host directory.
- A temporary container write appeared on NVMe and not on the old HDD copy;
  the temporary test file was removed afterwards.
- Immich server, PostgreSQL, Redis and machine-learning containers are healthy.
- Public API returned pong; website returned HTTP 200 with valid TLS.
- Boot mount configuration validated with no errors or warnings.

SNAPPER
Transferred snapshot numbers: 1, 4, 3720, 4131, 4540, 4724, 4725, 4726, 4727, 4728, 4729, 4742, 4751.
Original snapshot dates, descriptions, metadata and read-only data were kept.
Snapshot metadata SHA-256 checks and received-subvolume UUID checks passed.
A new snapshot 4752 was created through Snapper and
confirmed on the NVMe filesystem.

The immich configuration still uses SUBVOLUME=/storage/Immich. Its original
live retention policy was retained: 0 hourly, 7 daily, 0 weekly, 4 monthly,
0 yearly; creation and cleanup are enabled and their timers are active.
The installed configuration and its /HOMELAB source copy are synchronized.
The two 2025 setup snapshots were sent in full to preserve their older
security-label metadata; later snapshots used incremental send/receive.
Normal future retention/cleanup continues on NVMe. The retired HDD history
is no longer managed by that active path.

OFF-SITE BACKUPS
Kopia still backs up /storage/data and /storage/Immich to the existing B2
repository, with the same paths, source identity, retention and nightly timer.
The post-migration backup job completed successfully.
New Immich snapshot: 445bb6fb9e47824da8ed7caa73cac29f.
Snapshot start: 2026-11-07T02:31:23.250885625Z (UTC).
Failed files: 0.
An original image was restored from this NEW snapshot and matched both the
Immich database checksum and the NVMe file byte for byte.

Existing .snapshots exclusions are unchanged: Snapper history is local on
NVMe; Kopia keeps its separate off-site snapshot history.

CONFIGURATION
Updated installed and source fstab Immich entries to the NVMe UUID.
The Compose bind path stays /storage/Immich/uploads:/data and is documented.
Docker now requires the /storage/Immich mount before startup; Kopia's service
requires both /storage/data and /storage/Immich mounts. No images were pulled
or upgraded for the migration. PostgreSQL and ML cache were already on NVMe.

TRANSITION AND CAPACITY
Bulk baseline copy ran while Immich remained available. The app and image
updater were paused at 10:26:18 for the final sync, logical DB backup and
original-file verification. The checksum pass finished at 10:28:07; the
mount switched and Immich restarted immediately afterwards. Arcane, the
monitoring agent, and the normal timers were restored.
NVMe after migration: approximately 444 GiB used, 509 GiB free (47% used).
The other HDD datasets (media, shared files and Games) were not moved.

RECOVERY
Migration state, manifests, original configuration copies and a fresh logical
database dump are retained privately at:
/var/lib/immich-nvme-migration-20261107/
A migration recovery archive and updated configuration archive are stored at:
/storage/data/system-backups/immich-nvme-migration-20261107/
The updated configurations were also copied off-site in /storage/data
snapshot 84160ae7d750b586f57dadecf5f561e9.

Original HDD filesystem UUID: b57a5e4e-4648-40bf-916c-4e17b958d47e.
Original HDD subvolume: @immich (subvolume ID 257).
Extra read-only HDD checkpoints were retained as:
@immich-migration-initial-20261107 and @immich-migration-final-20261107.

An old HDD mount can be accessed read-only if recovery is necessary, but
DO NOT overwrite the active NVMe data or switch back without accounting for
new uploads made since this migration.

Checks covered file integrity, metadata, snapshots, app storage access,
service/API health and an off-site restore. An authenticated mobile/browser
upload workflow was not exercised. The HDD itself remains faulty; its other
data still needs protection/replacement.

Existing unrelated repository edits were preserved. No Git commit was made.
Recorded 2026-11-07T10:41:29+08:00.
