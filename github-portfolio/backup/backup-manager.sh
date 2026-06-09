#!/bin/bash
# =============================================================================
# backup-manager.sh
# Automated backup solution for Linux servers in clinical environments
# Author: Hatef Ramezani | IT-Systemadministrator
# =============================================================================

set -euo pipefail

# --- Configuration ---
BACKUP_ROOT="/mnt/backup"
LOG_FILE="/var/log/backup-manager.log"
RETENTION_DAYS=30
ALERT_EMAIL="it-admin@hospital.local"
TIMESTAMP=$(date +"%Y-%m-%d_%H-%M-%S")

# Backup targets: "name:/path/to/source"
BACKUP_TARGETS=(
    "etc:/etc"
    "home:/home"
    "app-data:/opt/hospital-apps"
    "db-dumps:/var/backups/mysql"
)

# --- Colors for terminal output ---
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

# --- Logging ---
log() {
    local level="$1"
    local message="$2"
    echo -e "$(date '+%Y-%m-%d %H:%M:%S') [$level] $message" | tee -a "$LOG_FILE"
}

# --- Send alert email on failure ---
send_alert() {
    local subject="$1"
    local body="$2"
    if command -v mail &>/dev/null; then
        echo "$body" | mail -s "[BACKUP ALERT] $subject" "$ALERT_EMAIL"
        log "INFO" "Alert sent to $ALERT_EMAIL"
    fi
}

# --- Check available disk space (minimum 10GB) ---
check_disk_space() {
    local target_dir="$1"
    local available_kb
    available_kb=$(df -k "$target_dir" | awk 'NR==2 {print $4}')
    local available_gb=$(( available_kb / 1024 / 1024 ))

    if [ "$available_gb" -lt 10 ]; then
        log "ERROR" "Insufficient disk space: ${available_gb}GB available (minimum 10GB required)"
        send_alert "Low Disk Space" "Backup failed: only ${available_gb}GB free on $target_dir"
        exit 1
    fi
    log "INFO" "Disk space OK: ${available_gb}GB available"
}

# --- Create backup with compression ---
create_backup() {
    local name="$1"
    local source="$2"
    local dest="$BACKUP_ROOT/$name/$TIMESTAMP"

    mkdir -p "$dest"

    log "INFO" "Starting backup: $name ($source -> $dest)"

    if tar -czf "$dest/${name}.tar.gz" \
        --exclude="*.tmp" \
        --exclude="*.log" \
        --exclude="/proc" \
        --exclude="/sys" \
        "$source" 2>/dev/null; then

        local size
        size=$(du -sh "$dest/${name}.tar.gz" | cut -f1)
        log "INFO" "${GREEN}Backup completed: $name | Size: $size${NC}"

        # Create checksum for integrity verification
        sha256sum "$dest/${name}.tar.gz" > "$dest/${name}.sha256"
        log "INFO" "Checksum created for $name"
    else
        log "ERROR" "${RED}Backup FAILED: $name${NC}"
        send_alert "Backup Failed: $name" "Backup of $source failed at $TIMESTAMP"
        return 1
    fi
}

# --- Verify backup integrity ---
verify_backup() {
    local name="$1"
    local dest="$BACKUP_ROOT/$name/$TIMESTAMP"

    if sha256sum -c "$dest/${name}.sha256" &>/dev/null; then
        log "INFO" "${GREEN}Integrity check passed: $name${NC}"
    else
        log "ERROR" "${RED}Integrity check FAILED: $name${NC}"
        send_alert "Integrity Check Failed" "Backup integrity verification failed for $name"
        return 1
    fi
}

# --- Remove old backups ---
cleanup_old_backups() {
    log "INFO" "Cleaning up backups older than $RETENTION_DAYS days..."
    find "$BACKUP_ROOT" -type d -mtime +"$RETENTION_DAYS" -exec rm -rf {} + 2>/dev/null || true
    log "INFO" "Cleanup completed"
}

# --- Generate backup report ---
generate_report() {
    local total_size
    total_size=$(du -sh "$BACKUP_ROOT" 2>/dev/null | cut -f1)
    log "INFO" "===== Backup Report ====="
    log "INFO" "Timestamp : $TIMESTAMP"
    log "INFO" "Total size: $total_size"
    log "INFO" "Targets   : ${#BACKUP_TARGETS[@]}"
    log "INFO" "========================="
}

# --- Main ---
main() {
    log "INFO" "===== Backup Manager Started ====="
    mkdir -p "$BACKUP_ROOT"
    check_disk_space "$BACKUP_ROOT"

    local success=0
    local failed=0

    for target in "${BACKUP_TARGETS[@]}"; do
        local name="${target%%:*}"
        local source="${target##*:}"

        if [ -d "$source" ]; then
            if create_backup "$name" "$source" && verify_backup "$name"; then
                (( success++ ))
            else
                (( failed++ ))
            fi
        else
            log "WARN" "${YELLOW}Source not found, skipping: $source${NC}"
        fi
    done

    cleanup_old_backups
    generate_report

    log "INFO" "Completed: $success succeeded, $failed failed"

    if [ "$failed" -gt 0 ]; then
        exit 1
    fi
}

main "$@"
