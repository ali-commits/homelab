#!/usr/bin/env bash
# Boot reconcile for the containers that must always be running.
#
# Why this exists: Docker's restart bookkeeping is not a guarantee. On 15 Sep 2026
# the host rebooted; `tuwunel` (restart: unless-stopped, exactly like every other
# container) was cleanly stopped at shutdown and then NOT restored on either of the
# next two boots, leaving the family Matrix server down for 49 hours. dockerd's log
# records no reason - it simply never considered the container again. This unit runs
# once after docker.service is up and starts anything on the list below that is not
# running, so recovery does not depend on Docker remembering what was up.
#
# This is deliberately NOT a repeating timer. A 5-minute keep-alive would also undo
# containers stopped on purpose (maintenance, debugging, a service you are retiring
# this week). Mid-day failures are the alerting path's job - check-messaging.sh for
# the messaging endpoints, Uptime Kuma for the rest.
#
# Adding a service: one line in CONTAINERS below. Only list containers whose absence
# breaks something for a user; do not list media/experiment stacks you stop by hand.
set -uo pipefail

LOG_FILE="${LOG_FILE:-/var/log/container-reconcile.log}"
RETRY_BASE="${RETRY_BASE:-/var/lib/container-reconcile}"

# shellcheck source=/dev/null
# An explicit NTFY_URL in the environment wins, which is what makes this script
# testable against a throwaway sink instead of the real notification service.
if [ -z "${NTFY_URL:-}" ] && [ -f /etc/default/notification-settings ]; then
    . /etc/default/notification-settings
fi
NTFY_URL="${NTFY_URL:-}"
NTFY_TOPIC="${NTFY_TOPIC:-${NTFY_DEFAULT_TOPIC:-system-alerts}}"

# name|what a user loses while it is down
CONTAINERS=(
    "traefik|every published hostname"
    "cloudflared|all public access"
    "adguard|DNS for the whole network"
    "ntfy|alert delivery"
    "uptime-kuma|service monitoring"
    "tuwunel|Matrix homeserver (family chat)"
    "element-web|Matrix web client"
    "zitadel|SSO/login"
    "zitadel-db|SSO database"
    "zitadel-login|SSO login UI"
    "forgejo|git hosting"
    "forgejo-db|git database"
    "vaultwarden|password manager"
    "postfix_relay|outbound mail from services"
    "n8n|automation"
    "n8n-postgres|automation database"
    "immich_server|photos"
    "immich_postgres|photos database"
    "immich_redis|photos cache"
    "karakeep|bookmarks"
    "karakeep-db|bookmarks database"
    "syncthing|file sync"
    "beszel|host metrics"
    "beszel-agent|host metrics agent"
)

install -d -m 755 "$(dirname "${RETRY_BASE}")"

log() { echo "[$(date '+%F %T')] $*" | tee -a "${LOG_FILE}"; }

# Best-effort, but retried: this unit runs seconds after boot, when ntfy itself is
# often still starting. A single POST would be lost exactly when it is most useful.
notify() {  # title, message
    local title="$1" msg="$2" attempt
    [ -n "${NTFY_URL}" ] || return 0
    for attempt in 1 2 3; do
        if curl -sS --max-time 15 -X POST "${NTFY_URL}/${NTFY_TOPIC}" \
                -H "Title: ${title}" \
                -H "Priority: 3" \
                -H "Tags: wrench,docker" \
                -d "${msg}" >/dev/null 2>&1; then
            return 0
        fi
        sleep 10
    done
    log "ntfy POST failed after 3 attempts: ${title}"
    return 1
}

started=()
failed=()
missing=()

for entry in "${CONTAINERS[@]}"; do
    IFS='|' read -r name note <<< "${entry}"
    state="$(docker inspect -f '{{.State.Status}}' "${name}" 2>/dev/null)" || {
        missing+=("${name}")
        log "MISSING  ${name} (no such container) - ${note}"
        continue
    }
    case "${state}" in
        running) ;;
        restarting)
            # Docker is already trying; do not fight it.
            log "RUNNING  ${name} (restarting under Docker's own policy)"
            ;;
        *)
            log "STARTING ${name} (was ${state}) - ${note}"
            if docker start "${name}" >/dev/null 2>&1; then
                started+=("${name}")
            else
                failed+=("${name}")
                log "FAILED   ${name} - docker start returned non-zero"
            fi
            ;;
    esac
done

if [ "${#started[@]}" -gt 0 ] || [ "${#failed[@]}" -gt 0 ] || [ "${#missing[@]}" -gt 0 ]; then
    body="Boot reconcile on $(hostname) at $(date '+%F %T')."
    [ "${#started[@]}" -gt 0 ] && body+=$'\n'"Started (${#started[@]}): ${started[*]}"
    [ "${#failed[@]}" -gt 0 ] && body+=$'\n'"Failed to start (${#failed[@]}): ${failed[*]}"
    [ "${#missing[@]}" -gt 0 ] && body+=$'\n'"Not found (${#missing[@]}): ${missing[*]}"
    notify "Container reconcile: ${#started[@]} started, ${#failed[@]} failed" "${body}"
else
    log "All ${#CONTAINERS[@]} must-run containers were already running; nothing to do."
fi

# Keep the log bounded; it is never rotated otherwise.
if [ -f "${LOG_FILE}" ] && [ "$(stat -c %s "${LOG_FILE}")" -gt 1048576 ]; then
    tail -n 200 "${LOG_FILE}" > "${LOG_FILE}.tmp" && mv "${LOG_FILE}.tmp" "${LOG_FILE}"
fi

[ "${#failed[@]}" -eq 0 ]
