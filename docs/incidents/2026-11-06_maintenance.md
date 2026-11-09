# RedRipper maintenance — 6 November 2026

Operational checks passed after repairs. **The HDD still needs attention: it reports one pending sector.** This is not a clean bill of health for the disk, even though its short self-test passed.

## Scope and baseline

Reviewed `/HOMELAB/AGENTS.md`, the existing knowledge graph, system maintenance/storage/network/security/snapshot/backup documentation, Docker operations documentation, and affected service documentation. Compared the live server with those expectations. The running system is Fedora 44, kernel `7.2.15-200.fc44.x86_64`, with Ethernet interface `enp5s0`; some older documentation still refers to Fedora 43 and other interface names.

The host has one NVMe system drive and one HDD. The HDD has no second disk providing redundancy. Stopped development containers were left alone. Sablier-managed applications were checked as services that should wake on demand, rather than assuming every stopped container was faulty.

## Repairs completed

| Issue | Repair and verification |
|---|---|
| Backup failed during boot because its DNS server was unreachable | Reran Kopia successfully for both protected folders. Added the actual network-online dependency and enabled NetworkManager's wait-online service for future boots. Boot-time readiness will need confirmation at the next normal reboot. |
| Backup timer ran at midnight despite documentation saying 02:00 | Set `OnCalendar=*-*-* 02:00:00`, retaining the existing 30-minute random delay. Removed the timer's `Requires=` relationship that could start the backup when the timer itself started. |
| Disk scrub could announce success immediately, with zero bytes checked | Changed it to run `btrfs scrub start -B` in the foreground, propagate failures, and keep systemd attached until completion. Removed the scrub timer's immediate-start dependency. Three isolated regression checks pass. The full SSD read-only scrub then completed with no errors. |
| Storage warnings were not being sent | Both the scrub and SMART-monitor scripts now use the configured `NTFY_DEFAULT_TOPIC` when no explicit topic is set. Regression checks pass. The normal hourly monitor successfully delivered the HDD pending-sector warning to `system-alerts`. |
| Arcane management page offline after an interrupted self-update | Started the existing Arcane container. Its health check and public management page passed. Its configured automatic update jobs resumed; an observed update run completed with zero failures. These jobs briefly restarted services during verification. |
| Outline, Paperless, Paperless GPT, and Lobe Chat could not wake because their old Docker networks were missing | Recreated affected containers/networks using their existing installed image IDs. Confirmed environment settings and persistent bind mounts matched before recreation. No application data directories were replaced. |
| AFFiNE never became ready as a wake-on-demand group | Removed its one-shot migration container from the Sablier group, enabled Sablier's existing restart-policy support, and set the long-running AFFiNE app to `unless-stopped`. The migration exited successfully and the application became ready. |
| Lobe Chat attachment-storage hostnames did not resolve | Restored the two documented Cloudflare tunnel routes and DNS records: `minio-lobe.alimunee.com` and `minio-console-lobe.alimunee.com`. Public TLS and health/console checks passed. |
| Attachment requests failed while the chat stack slept | Kept MinIO running independently of the chat app's Sablier group. A direct test with the chat application and database stopped returned HTTP 200 from both the storage health endpoint and console. The chat app and database remain on demand. |
| Invalid global systemd configuration produced boot warnings | Added the proper section and commented the previously ignored timeout assignments. Retained the effective 90-second defaults rather than unexpectedly activating shorter shutdown timeouts. |

Changes to installed maintenance scripts and units were also applied to their source copies in `/HOMELAB/configs/`.

## Verification results

| Area | Evidence |
|---|---|
| System services | No failed systemd units at the final check. |
| Containers | No running unhealthy containers and no containers in a restart loop at the final checks. |
| Public services | Checked 48 hostnames through the public HTTPS route. 46 returned successful responses or redirects after waiting for on-demand services to become ready. Sonarr and Stirling PDF returned HTTP 401, indicating authentication is required. The Matrix discovery endpoint was used for the apex domain, whose bare root normally returns 404. |
| Important protocols | Matrix client-version endpoint and Zitadel OIDC discovery responded successfully. AdGuard answered DNS queries. The mail queue was empty. |
| Networking | Router and internet probes succeeded without packet loss. No recurrence of the earlier Ethernet watchdog/reset errors was observed during these checks. Tailscale reported running with no health warnings. |
| Capacity | NVMe approximately 27% used, HDD approximately 49% used. RAM had substantial available capacity; no storage cleanup was needed to resolve capacity pressure. |
| SSD | SMART overall pass, zero media/data-integrity errors, 7% endurance used. Full read-only Btrfs scrub completed in about 110 seconds with no errors. |
| HDD | Overall SMART pass; short self-test completed without error. One pending sector and one historical reported-uncorrectable count remain. Btrfs device error counters were zero. No current completed HDD scrub was available; the previous automation had not completed a real scan. |
| Snapshots | Recent snapshots exist for root, application data, Immich, and shared data. A pre-repair application-data snapshot was created: data snapshot **5361**. |
| Off-site backups | Fresh Kopia snapshots for `/storage/data` and `/storage/Immich`, each with zero failed files. Latest snapshot IDs: `eaf140ef6f3bd2421b0d352688c66b60` and `bfe169324b725b552e2072ade812a7f4`. |
| Backup verification | Kopia verified the two latest snapshots, processing 179,372 objects and reading a random 1% sample: 1,083 files, about 1.6 GB. It exited successfully. This was a sample verification, not a complete download of every backed-up file. |
| Restore test | Restored the latest Forgejo dump from B2, compared the recovered bytes with the original, and checked all 118 ZIP entries. Exact match; SHA-256 `e476ba0c125835d20cda2908ba72260e0fc57e0e93d69365d8e80edf331d4efc`. Removed the temporary restore files afterwards. |
| Time and power | Chrony synchronized with normal leap status. Balanced power profile active, CPU boost disabled as documented, fans reporting speed. |
| GPU | GTX 1070 visible to the host and Jellyfin; Jellyfin and Immich ML configured with the NVIDIA runtime. No new inference or media-transcoding workload was initiated. |
| Access controls | SSH and Fail2ban configuration checks passed. Firewalld and both SSH protection jails active. SELinux remains permissive, matching the documented configuration. |
| Updates | Two libheif updates remain pending because RPM Fusion's installed `libheif-freeworld` requires the older exact version. No packages were removed or forcibly replaced. `dnf check` passed; the reboot check reported that a reboot was unnecessary. |

## Remaining actions and limits

1. **HDD: protect irreplaceable files and plan further testing or replacement.** A short test passing does not remove the pending-sector warning. The drive estimates about **524 minutes** for an extended SMART test; that test and a full HDD scrub were not completed in this session. If the pending sector persists or its count increases, replacement should be prioritized. No destructive write test, sector rewriting, or forced remapping was attempted.
2. **Backup coverage is deliberately limited.** B2 currently covers `/storage/data` and `/storage/Immich`. It does not cover `/storage/media`, `/storage/shared`, Games, or `/HOMELAB` as independent backup targets. Copy irreplaceable unprotected files to another device or backup destination, especially given the HDD warning.
3. **Database recovery coverage needs expansion.** The documented automated logical dumps cover Forgejo and Tuwunel. Successful Kopia verification proves stored data can be read, not that snapshots of every other live database are application-consistent. No full disaster-recovery rebuild was performed.
4. **Codec updates await matching repository packages.** Retry the normal update path once Fedora and RPM Fusion versions match. Forcing removal of `libheif-freeworld` was avoided because that would alter available codecs.
5. **Web checks cover availability, not every user workflow.** Authenticated logins, document editing, photo uploads, AI API calls, mail delivery, and complete backup restoration into a separate server were not exercised.

## Rollback and records

- Original maintenance scripts, units, and affected Compose files: `/var/backups/redripper-maintenance-20261106-104353/` (root-only directory).
- Pre-repair application data snapshot: Snapper config `data`, snapshot `5361`. Do not roll back the whole data snapshot while services are running; that would revert unrelated application writes too.
- Cloudflare route rollback, if needed: `/HOMELAB/scripts/flared delete minio-lobe` and `/HOMELAB/scripts/flared delete minio-console-lobe`. A post-change tunnel configuration copy is stored with the maintenance backups.
- Regression checks: `python3 /HOMELAB/tests/test_scrub.py` and `python3 /HOMELAB/tests/test_notifications.py`.
- Existing edits to `services/.env.global` and the existing Linkwarden deletions were preserved. No Git commit was made.
- This report is also stored at `/HOMELAB/docs/incidents/2026-11-06_maintenance.md`.

Implementation references: [Btrfs foreground scrub behavior](https://btrfs.readthedocs.io/en/latest/btrfs-scrub.html), [Kopia verification scope](https://kopia.io/docs/advanced/consistency/), and [Sablier one-shot dependency handling](https://sablierapp.dev/v1.15/how-to-guides/startup-dependencies/depends-on/).
