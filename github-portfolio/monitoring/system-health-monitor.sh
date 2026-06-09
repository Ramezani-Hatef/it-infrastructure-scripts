#!/bin/bash
# =============================================================================
# system-health-monitor.sh
# System health monitoring for Linux servers — clinical/production environment
# Integrates with Zabbix via zabbix_sender or sends email alerts standalone
# Author: Hatef Ramezani | IT-Systemadministrator
# =============================================================================

set -uo pipefail

# --- Thresholds ---
CPU_WARN=70
CPU_CRIT=90
MEM_WARN=80
MEM_CRIT=95
DISK_WARN=75
DISK_CRIT=90
LOAD_WARN=4
LOAD_CRIT=8

# --- Config ---
ALERT_EMAIL="it-admin@hospital.local"
LOG_FILE="/var/log/health-monitor.log"
HOSTNAME=$(hostname -f)
ZABBIX_SERVER="zabbix.hospital.local"
ZABBIX_HOST="$HOSTNAME"

# --- Status codes ---
OK=0
WARNING=1
CRITICAL=2

# --- Output colors ---
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m'

log() {
    echo "$(date '+%Y-%m-%d %H:%M:%S') $1" | tee -a "$LOG_FILE"
}

send_alert() {
    local severity="$1"
    local check="$2"
    local value="$3"
    local message="[$severity] $HOSTNAME - $check: $value"
    log "ALERT: $message"

    # Send to Zabbix if available
    if command -v zabbix_sender &>/dev/null; then
        zabbix_sender -z "$ZABBIX_SERVER" -s "$ZABBIX_HOST" \
            -k "custom.alert[$check]" -o "$value" &>/dev/null || true
    fi

    # Also send email for CRITICAL
    if [ "$severity" = "CRITICAL" ] && command -v mail &>/dev/null; then
        echo "$message" | mail -s "[CRITICAL] $HOSTNAME Health Alert" "$ALERT_EMAIL"
    fi
}

# --- CPU Check ---
check_cpu() {
    local cpu_idle
    cpu_idle=$(top -bn1 | grep "Cpu(s)" | awk '{print $8}' | tr -d '%')
    local cpu_usage
    cpu_usage=$(echo "100 - $cpu_idle" | bc 2>/dev/null || echo "0")
    cpu_usage=${cpu_usage%.*}

    if [ "$cpu_usage" -ge "$CPU_CRIT" ]; then
        echo -e "${RED}[CRITICAL] CPU: ${cpu_usage}%${NC}"
        send_alert "CRITICAL" "cpu_usage" "${cpu_usage}%"
        return $CRITICAL
    elif [ "$cpu_usage" -ge "$CPU_WARN" ]; then
        echo -e "${YELLOW}[WARNING]  CPU: ${cpu_usage}%${NC}"
        send_alert "WARNING" "cpu_usage" "${cpu_usage}%"
        return $WARNING
    else
        echo -e "${GREEN}[OK]       CPU: ${cpu_usage}%${NC}"
        return $OK
    fi
}

# --- Memory Check ---
check_memory() {
    local mem_info
    mem_info=$(free | grep Mem)
    local total used
    total=$(echo "$mem_info" | awk '{print $2}')
    used=$(echo "$mem_info" | awk '{print $3}')
    local mem_pct=$(( used * 100 / total ))

    if [ "$mem_pct" -ge "$MEM_CRIT" ]; then
        echo -e "${RED}[CRITICAL] Memory: ${mem_pct}%${NC}"
        send_alert "CRITICAL" "memory_usage" "${mem_pct}%"
        return $CRITICAL
    elif [ "$mem_pct" -ge "$MEM_WARN" ]; then
        echo -e "${YELLOW}[WARNING]  Memory: ${mem_pct}%${NC}"
        send_alert "WARNING" "memory_usage" "${mem_pct}%"
        return $WARNING
    else
        echo -e "${GREEN}[OK]       Memory: ${mem_pct}%${NC}"
        return $OK
    fi
}

# --- Disk Check ---
check_disk() {
    local worst_status=$OK
    while IFS= read -r line; do
        local usage mount
        usage=$(echo "$line" | awk '{print $5}' | tr -d '%')
        mount=$(echo "$line" | awk '{print $6}')

        # Skip non-important mounts
        [[ "$mount" == /sys* || "$mount" == /proc* || "$mount" == /dev* ]] && continue

        if [ "$usage" -ge "$DISK_CRIT" ]; then
            echo -e "${RED}[CRITICAL] Disk $mount: ${usage}%${NC}"
            send_alert "CRITICAL" "disk_usage[$mount]" "${usage}%"
            worst_status=$CRITICAL
        elif [ "$usage" -ge "$DISK_WARN" ]; then
            echo -e "${YELLOW}[WARNING]  Disk $mount: ${usage}%${NC}"
            send_alert "WARNING" "disk_usage[$mount]" "${usage}%"
            [ $worst_status -lt $WARNING ] && worst_status=$WARNING
        else
            echo -e "${GREEN}[OK]       Disk $mount: ${usage}%${NC}"
        fi
    done < <(df -h | tail -n +2)
    return $worst_status
}

# --- Load Average Check ---
check_load() {
    local load
    load=$(cat /proc/loadavg | awk '{print $1}')
    local load_int=${load%.*}

    if [ "$load_int" -ge "$LOAD_CRIT" ]; then
        echo -e "${RED}[CRITICAL] Load Average: $load${NC}"
        send_alert "CRITICAL" "load_average" "$load"
        return $CRITICAL
    elif [ "$load_int" -ge "$LOAD_WARN" ]; then
        echo -e "${YELLOW}[WARNING]  Load Average: $load${NC}"
        send_alert "WARNING" "load_average" "$load"
        return $WARNING
    else
        echo -e "${GREEN}[OK]       Load Average: $load${NC}"
        return $OK
    fi
}

# --- Service Check ---
check_services() {
    local services=("sshd" "nginx" "docker" "cron")
    local worst_status=$OK

    for svc in "${services[@]}"; do
        if systemctl is-active --quiet "$svc" 2>/dev/null; then
            echo -e "${GREEN}[OK]       Service $svc: running${NC}"
        else
            echo -e "${YELLOW}[WARNING]  Service $svc: not running${NC}"
            send_alert "WARNING" "service[$svc]" "not running"
            worst_status=$WARNING
        fi
    done
    return $worst_status
}

# --- Main ---
main() {
    echo "======================================"
    echo " System Health Monitor — $HOSTNAME"
    echo " $(date '+%Y-%m-%d %H:%M:%S')"
    echo "======================================"

    local overall=$OK

    check_cpu     || overall=$?
    check_memory  || overall=$?
    check_disk    || overall=$?
    check_load    || overall=$?
    check_services || [ $? -lt $overall ] || overall=$?

    echo "--------------------------------------"
    case $overall in
        $OK)       echo -e "${GREEN}Overall Status: OK${NC}" ;;
        $WARNING)  echo -e "${YELLOW}Overall Status: WARNING${NC}" ;;
        $CRITICAL) echo -e "${RED}Overall Status: CRITICAL${NC}" ;;
    esac
    echo "======================================"

    log "Health check completed with status: $overall"
    return $overall
}

main "$@"
