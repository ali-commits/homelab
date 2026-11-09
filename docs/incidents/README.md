# Incidents

Post-mortems and incident records for the homelab.

| Date                                                  | Incident                                                  | Status                          |
| ----------------------------------------------------- | --------------------------------------------------------- | ------------------------------- |
| [2026-03-20](./2026-03-20_nvme-storage-exhaustion.md) | NVMe storage exhaustion (btrfs + Docker CoW accumulation) | Resolved — MongoDB 8.2.5 SIGSEGV on kernel 6.19; checkmate removed |
| [2026-11-06](./2026-11-06_maintenance.md) | Maintenance repairs, backup verification, and HDD pending-sector warning |
| [2026-11-06](./2026-11-06_fedora45-upgrade.md) | Fedora 45 upgrade, NVIDIA startup ordering, and reboot verification |
| [2026-11-07](./2026-11-07_immich-nvme-migration.md) | Full Immich subvolume and Snapper history migrated to NVMe; B2 backup and restore verified |
| [2026-11-06](./2026-11-06_sda-smart-test.md) | HDD extended SMART test stopped at 90% remaining with a read failure; pending sector remains | Open — plan drive replacement; irreplaceable files are not fully backed up |
