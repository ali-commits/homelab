# System Maintenance

## Configuration Files Location
- **Maintenance Scripts**: `/HOMELAB/configs/scripts/` → `/usr/local/bin/`
- **Systemd Services**: `/HOMELAB/configs/systemd/` → `/etc/systemd/system/`

## Automated Maintenance Schedule

| Task                    | Frequency | Purpose              | Implementation                                                                                                     |
| ----------------------- | --------- | -------------------- | ------------------------------------------------------------------------------------------------------------------ |
| **SMART/Btrfs Monitor** | Daily 09:00     | Health monitoring    | `btrfs-smart-monitor.timer`                                                                                        |
| **Storage Monitor**     | On demand | CoW growth detection | `/HOMELAB/scripts/storage-monitor.sh` — logs to `/storage/data/logs/storage-monitor/` (cron removed post-incident) |
| **Btrfs Scrub**         | Weekly    | Data integrity       | `btrfs-scrub.timer`                                                                                                |
| **Snapshot Cleanup**    | Automatic | Space management     | Snapper timeline cleanup                                                                                           |
| **Security Updates**    | Daily     | System security      | Unattended upgrades                                                                                                |
| **Container Reconcile** | At boot   | Start must-run containers Docker left stopped | `container-reconcile.service` — runs once after `docker.service` |

## Container Reconcile (boot)

`container-reconcile.service` starts every container on its must-run list that is not
running, once `docker.service` is up. It exists because Docker's restart bookkeeping is
not a guarantee: on 15 Sep 2026 the host rebooted, `tuwunel` was stopped cleanly at
shutdown, and Docker then failed to restore it on that boot *and* the next one — 49
hours of downtime, with nothing in dockerd's log to explain the omission.

- **Script**: `/usr/local/bin/container-reconcile.sh` — the must-run list is inside it
- **Log**: `/var/log/container-reconcile.log`; also posts an ntfy summary when it starts anything
- **Not a timer, on purpose**: it runs once per boot. A 5-minute keep-alive would also undo
  containers stopped deliberately (maintenance, debugging); mid-day failures are the alerting
  path's job — Uptime Kuma and `check-messaging.sh`.
- **Verify**: `systemctl start container-reconcile.service` then read the log; with everything
  already up it writes one "nothing to do" line.

## Manual Maintenance Tasks

### Daily Tasks
- **Automated**: SMART status checks
- **Automated**: System monitoring alerts
- **Automated**: Snapshot creation/cleanup
- **Automated**: Security updates

### Weekly Tasks
- **Automated**: Btrfs scrub operations
- **Manual**: Docker cleanup
- **Manual**: Package cleanup
- **Manual**: Log review

### Monthly Tasks
- **Manual**: Performance review
- **Manual**: Security audit
- **Manual**: Storage optimization
- **Manual**: Backup verification

## Maintenance Commands

### System Health Checks
```bash
# Overall system status
sudo /usr/local/bin/btrfs-smart-monitor.sh

# Filesystem usage
sudo btrfs filesystem usage /
sudo btrfs filesystem usage /storage/media

# Check all timers
systemctl list-timers --all

# Storage health
df -h
sudo smartctl -H /dev/nvme0n1
sudo smartctl -H /dev/sda
```

### Time Synchronisation
```bash
# Offset, source and leap status
chronyc tracking

# Is the clock actually synchronised?
timedatectl | sed -n '1,7p'

# Source list — a '^?' entry or 'Reach 0' is a source that never answered
chronyc sources -v

# Step the clock immediately, once the source list is correct
sudo chronyc makestep
```

**Configured in `/etc/chrony.conf`**: `pool 2.fedora.pool.ntp.org iburst` plus
`server time.cloudflare.com iburst`. Back the file up before editing
(`sudo cp -a /etc/chrony.conf /etc/chrony.conf.orig-$(date +%Y%m%d)`) and restart
`chronyd` afterwards.

**A configured source is not a working source.** This host once carried a single
hardcoded NTP server that had quietly stopped answering, with no DHCP-supplied
fallback. The clock drifted **354 seconds fast** while `chronyc` still looked
configured, and the damage surfaced as authentication failures rather than clock
failures: every OIDC and API token in the stack (Zitadel, Forgejo, Tuwunel,
Element) is timestamp-validated, and Google service-account authentication failed
outright with `invalid_grant: Invalid JWT`. Keep at least two independent sources.

Verify the fix against something outside the host — `chronyc` alone can report
healthy against a source that is itself wrong:

```bash
for h in https://www.google.com https://cloudflare.com; do
  hdr=$(curl -sSI "$h" | grep -i '^date:' | sed 's/^[Dd]ate: //')
  echo "$h offset=$(( $(date -u +%s) - $(date -u -d "$hdr" +%s) ))s"
done
```

### Btrfs Maintenance
```bash
# Manual scrub (can take hours)
sudo btrfs scrub start /
sudo btrfs scrub start /storage/Immich
sudo btrfs scrub start /storage/media

# Check scrub status
sudo btrfs scrub status /

# Manual balance (if needed)
sudo btrfs balance start -dusage=50 /storage/media

# Filesystem defragmentation
sudo btrfs filesystem defragment -r /home
```

### Security Maintenance
```bash
# Check fail2ban status
sudo fail2ban-client status
sudo fail2ban-client status sshd

# SSH security audit
sudo journalctl -u sshd --since "1 day ago" | grep -E "(Failed|Accepted)"

# Update system manually (Fedora)
sudo dnf update && sudo dnf upgrade
```

### Docker Maintenance
```bash
# Clean up Docker resources
docker system prune -f

# Remove unused volumes
docker volume prune -f

# Remove unused images
docker image prune -a -f

# Check container health
docker ps --format "table {{.Names}}\t{{.Status}}\t{{.Health}}"

# Check resource usage
docker stats --no-stream

# Update containers (Arcane handles this automatically)
# Manual update if needed:
# cd /HOMELAB/services && find . -name "compose.yml" -execdir docker-compose pull \;
```

## Performance Optimization

### Storage Optimization
| Task                   | Command                                      | Frequency |
| ---------------------- | -------------------------------------------- | --------- |
| **TRIM SSD**           | `sudo fstrim -av`                            | Weekly    |
| **Compress old files** | `sudo btrfs filesystem defragment -czstd`    | Monthly   |
| **Balance metadata**   | `sudo btrfs balance start -mfilter=usage=50` | As needed |

### Memory/CPU Optimization
```bash
# Check system resources
htop
iostat -x 1 5

# Clear system caches (if needed)
sudo sync && sudo sysctl vm.drop_caches=3

# Check high resource processes
ps aux --sort=-%cpu | head -10
ps aux --sort=-%mem | head -10
```

### Power Management Checks
```bash
# Check tuned profile is active
tuned-adm active

# Verify boost is disabled
cat /sys/devices/system/cpu/cpufreq/boost  # should be 0

# Check boost-disable service is running
systemctl status cpu-boost-disable

# Check available C-states (should show POLL, C1, C2)
cat /sys/devices/system/cpu/cpu0/cpuidle/state*/name

# Live power draw and C-state residency (5s sample)
sudo turbostat --interval 5 --show Pkg%pc6,Core%c6,CPU%c1,PkgWatt,CoreTmp

# Quick temp + fan check
sensors | grep -E "Tdie|CPU Temp|CPU Fan|CPU OPT"
```

## Troubleshooting Common Issues

### Storage Issues
| Problem             | Diagnosis                | Solution                              |
| ------------------- | ------------------------ | ------------------------------------- |
| **High disk usage** | `dust -sh /*`            | Clean logs, Docker cleanup            |
| **Btrfs errors**    | `sudo btrfs dev stats /` | Run scrub, check hardware             |
| **Slow I/O**        | `sudo iotop`             | Check disk health, balance filesystem |

### Service Issues
| Problem               | Diagnosis                    | Solution                          |
| --------------------- | ---------------------------- | --------------------------------- |
| **Timer not running** | `systemctl list-timers`      | Enable/restart timer              |
| **Service failed**    | `journalctl -u service-name` | Check logs, fix configuration     |
| **High load**         | `uptime`                     | Identify resource-heavy processes |

### Emergency Procedures
```bash
# Stop all non-essential services
sudo systemctl stop docker

# Emergency storage cleanup
sudo dnf autoremove && sudo dnf clean all
sudo journalctl --vacuum-time=7d

# Force filesystem check (if unmountable)
sudo btrfs check --readonly /dev/device
```

## Maintenance Checklist

### Weekly Checklist
- [ ] Review monitoring alerts
- [ ] Check service status: `systemctl --failed`
- [ ] Verify backup integrity
- [ ] Review disk usage: `df -h`
- [ ] Check security logs
- [ ] Update documentation if needed

### Monthly Checklist
- [ ] Review system performance
- [ ] Update system packages
- [ ] Security audit (SSH logs, fail2ban)
- [ ] Capacity planning review
- [ ] Test disaster recovery procedures
- [ ] Review and update documentation

---
*For automated monitoring details, see: [System Monitoring](monitoring.md)*

## Fedora 45 boot ordering — 2026-11-06

Docker waits for `akmods.service` and `nvidia-persistenced.service` before starting containers. NVIDIA persistence waits for akmods and loads the NVIDIA module first. This prevents GPU containers failing before a new kernel module is built. Overrides are in `/etc/systemd/system/docker.service.d/50-redripper-nvidia.conf` and `/etc/systemd/system/nvidia-persistenced.service.d/50-redripper-akmods.conf`, with source copies under `/HOMELAB/configs/systemd/`. A new-kernel boot may take longer while akmods compiles. See [upgrade record](../incidents/2026-11-06_fedora45-upgrade.md).
