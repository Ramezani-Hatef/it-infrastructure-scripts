#!/bin/bash
# =============================================================================
# ad-user-sync.sh
# Active Directory user account automation via LDAP
# Use case: bulk onboarding / offboarding in hospital environment
# Author: Hatef Ramezani | IT-Systemadministrator
# =============================================================================

set -euo pipefail

# --- Configuration ---
AD_SERVER="ldap://dc01.hospital.local"
AD_BASE_DN="DC=hospital,DC=local"
AD_ADMIN_DN="CN=IT-Admin,OU=ServiceAccounts,DC=hospital,DC=local"
AD_ADMIN_PASS="${AD_ADMIN_PASSWORD:-}"  # Set via environment variable
LOG_FILE="/var/log/ad-user-sync.log"
CSV_FILE="${1:-}"  # Input CSV: username,firstname,lastname,department,role

# --- Logging ---
log() {
    echo "$(date '+%Y-%m-%d %H:%M:%S') [$1] $2" | tee -a "$LOG_FILE"
}

# --- Validate dependencies ---
check_deps() {
    for cmd in ldapadd ldapsearch ldapmodify; do
        if ! command -v "$cmd" &>/dev/null; then
            log "ERROR" "Missing dependency: $cmd (install ldap-utils)"
            exit 1
        fi
    done
}

# --- Check if user exists in AD ---
user_exists() {
    local username="$1"
    ldapsearch -x -H "$AD_SERVER" \
        -D "$AD_ADMIN_DN" -w "$AD_ADMIN_PASS" \
        -b "$AD_BASE_DN" \
        "(sAMAccountName=$username)" dn 2>/dev/null | grep -q "dn:"
}

# --- Create new user ---
create_user() {
    local username="$1"
    local firstname="$2"
    local lastname="$3"
    local department="$4"
    local role="$5"
    local ou="OU=${department},OU=Staff,${AD_BASE_DN}"
    local full_name="${firstname} ${lastname}"
    local tmp_password="Hospital@$(date +%Y)!"  # Force change on first login

    if user_exists "$username"; then
        log "WARN" "User already exists, skipping: $username"
        return 0
    fi

    local ldif
    ldif=$(cat <<EOF
dn: CN=${full_name},${ou}
objectClass: top
objectClass: person
objectClass: organizationalPerson
objectClass: user
cn: ${full_name}
sAMAccountName: ${username}
userPrincipalName: ${username}@hospital.local
givenName: ${firstname}
sn: ${lastname}
displayName: ${full_name}
department: ${department}
title: ${role}
mail: ${username}@hospital.local
userAccountControl: 512
EOF
)

    if echo "$ldif" | ldapadd -x -H "$AD_SERVER" \
        -D "$AD_ADMIN_DN" -w "$AD_ADMIN_PASS" &>/dev/null; then
        log "INFO" "User created successfully: $username ($full_name, $department)"
    else
        log "ERROR" "Failed to create user: $username"
        return 1
    fi
}

# --- Disable user (offboarding) ---
disable_user() {
    local username="$1"

    if ! user_exists "$username"; then
        log "WARN" "User not found: $username"
        return 0
    fi

    # userAccountControl 514 = disabled account
    local ldif
    ldif=$(cat <<EOF
dn: CN=$(ldapsearch -x -H "$AD_SERVER" -D "$AD_ADMIN_DN" -w "$AD_ADMIN_PASS" \
    -b "$AD_BASE_DN" "(sAMAccountName=$username)" dn 2>/dev/null | grep "^dn:" | cut -d' ' -f2-)
changetype: modify
replace: userAccountControl
userAccountControl: 514
EOF
)

    if echo "$ldif" | ldapmodify -x -H "$AD_SERVER" \
        -D "$AD_ADMIN_DN" -w "$AD_ADMIN_PASS" &>/dev/null; then
        log "INFO" "User disabled: $username"
    else
        log "ERROR" "Failed to disable user: $username"
        return 1
    fi
}

# --- Process CSV file ---
process_csv() {
    local file="$1"
    local created=0 skipped=0 failed=0

    log "INFO" "Processing CSV: $file"

    while IFS=',' read -r action username firstname lastname department role; do
        # Skip header line
        [[ "$action" == "action" ]] && continue
        # Skip empty lines
        [[ -z "$username" ]] && continue

        case "$action" in
            create)
                if create_user "$username" "$firstname" "$lastname" "$department" "$role"; then
                    (( created++ ))
                else
                    (( failed++ ))
                fi
                ;;
            disable)
                if disable_user "$username"; then
                    (( skipped++ ))
                else
                    (( failed++ ))
                fi
                ;;
            *)
                log "WARN" "Unknown action '$action' for user $username"
                ;;
        esac
    done < "$file"

    log "INFO" "Summary: Created=$created, Processed=$skipped, Failed=$failed"
}

# --- Main ---
main() {
    log "INFO" "===== AD User Sync Started ====="
    check_deps

    if [ -z "$AD_ADMIN_PASS" ]; then
        log "ERROR" "AD_ADMIN_PASSWORD environment variable not set"
        exit 1
    fi

    if [ -z "$CSV_FILE" ] || [ ! -f "$CSV_FILE" ]; then
        log "ERROR" "Usage: $0 <users.csv>"
        log "ERROR" "CSV format: action,username,firstname,lastname,department,role"
        exit 1
    fi

    process_csv "$CSV_FILE"
    log "INFO" "===== AD User Sync Completed ====="
}

main "$@"
