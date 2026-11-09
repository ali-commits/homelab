# HDD extended SMART test — 6 November 2026

Drive: `/dev/sda`, 4 TB WDC WD40EJRX-89T1XY0.

An extended background self-test started at 19:07 Malaysia time. It stopped early with **Completed: read failure**, 90% remaining, first error at LBA **471242668**. The pending-sector count remained **1**, reallocated sectors **0**, and offline-uncorrectable count **0**. The overall SMART threshold check still reported PASSED; this does not override the failed extended self-test.

Protect irreplaceable files and plan drive replacement. Immich is covered by the configured off-site backup; `/storage/shared`, `/storage/media`, and `/storage/Games` are not. No destructive repair was attempted.

The Btrfs/SMART monitoring timer was changed from hourly to daily at **09:00 Asia/Kuala_Lumpur**, with persistent catch-up enabled. Both installed and source timer files were updated. Original timer files are saved in `/var/backups/disk-monitor-daily-20261106/`. A one-time reminder was set for 7 November at 09:00 Malaysia time to review these results.
