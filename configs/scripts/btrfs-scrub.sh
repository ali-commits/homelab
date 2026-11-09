#!/bin/bash

# Btrfs Scrub Script for Homelab
# Performs data integrity checks on Btrfs filesystems

# Load notification settings
if [ -f /etc/default/notification-settings ]; then
    source /etc/default/notification-settings
else
    NTFY_URL="http://homelab.local:8080"
    NTFY_TOPIC="homelab-alerts"
fi

NTFY_TOPIC="${NTFY_TOPIC:-${NTFY_DEFAULT_TOPIC:-system-alerts}}"

LOG_FILE="/var/log/btrfs-scrub.log"

# Function to log messages
log_message() {
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] $1" | tee -a "$LOG_FILE"
}

# Function to send notifications
send_notification() {
    local title="$1"
    local message="$2"
    local priority="${3:-3}"
    
    if [ -n "$NTFY_URL" ] && [ -n "$NTFY_TOPIC" ]; then
        curl -s -X POST "$NTFY_URL/$NTFY_TOPIC" \
            -H "Title: $title" \
            -H "Priority: $priority" \
            -H "Tags: maintenance,storage" \
            -d "$message"
    fi
    
    log_message "NOTIFICATION: $title - $message"
}

# Function to scrub filesystem
scrub_filesystem() {
    local mount_point="$1"
    local fs_name="$2"
    
    log_message "Starting scrub for $fs_name ($mount_point)"
    send_notification "Btrfs Scrub Started" "Starting data integrity check for $fs_name" 2
    
    # Stay in the foreground so systemd tracks the worker and its exit status.
    # A background worker can be killed when this oneshot service exits.
    if btrfs scrub start -B "$mount_point"; then
        local scrub_result
        scrub_result=$(btrfs scrub status "$mount_point")
        log_message "Scrub completed for $mount_point"
        send_notification "Btrfs Scrub Completed" "Data integrity check completed successfully for $fs_name" 2
        log_message "Scrub result: $scrub_result"
    else
        local status=$?
        log_message "Scrub failed for $mount_point (exit $status)"
        send_notification "Btrfs Scrub Failed" "Scrub failed for $fs_name (exit $status); check $LOG_FILE" 5
        return "$status"
    fi
}

# Main function
main() {
    local failed=0
    log_message "Starting scheduled Btrfs scrub"
    
    # Scrub SSD filesystem (root)
    scrub_filesystem "/" "SSD Root" || failed=1
    
    # Scrub HDD RAID filesystem
    scrub_filesystem "/storage/media" "HDD Storage" || failed=1
    
    log_message "Scheduled Btrfs scrub completed"
    return "$failed"
}

main "$@"
