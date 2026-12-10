#!/bin/bash

BASE="${BASE:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}"

SCOPE_DIR="$BASE/scope"
SCOPE_FILE="$SCOPE_DIR/targets.txt"

mkdir -p "$SCOPE_DIR"
touch "$SCOPE_FILE"

# Validate domain or IPv4
validate_target() {
    local target="${1,,}"

    [[ "$target" =~ ^([a-z0-9]([a-z0-9-]*[a-z0-9])?\.)+[a-z]{2,63}$ ]] && return 0

    if [[ "$target" =~ ^([0-9]{1,3}\.){3}[0-9]{1,3}$ ]]; then
        IFS='.' read -ra octets <<< "$target"
        for octet in "${octets[@]}"; do
            (( 10#$octet <= 255 )) || return 1
        done
        return 0
    fi

    return 1
}

# Add authorized target
scope_add() {
    read -rp "Enter authorized domain or IPv4: " target
    target="${target,,}"

    if ! validate_target "$target"; then
        echo "[-] Invalid target format."
        return 1
    fi

    if grep -Fxq "$target" "$SCOPE_FILE"; then
        echo "[-] Target already exists."
        return 1
    fi

    echo "$target" >> "$SCOPE_FILE"
    echo "[+] Target added to scope."
}

# Display targets
scope_list() {
    echo
    echo "========== AUTHORIZED SCOPE =========="

    if [[ ! -s "$SCOPE_FILE" ]]; then
        echo "No authorized targets registered."
    else
        nl -ba "$SCOPE_FILE"
    fi

    echo "======================================"
}

# Remove target
scope_remove() {
    read -rp "Enter target to remove: " target
    target="${target,,}"

    if ! grep -Fxq "$target" "$SCOPE_FILE"; then
        echo "[-] Target not found."
        return 1
    fi

    grep -Fvx "$target" "$SCOPE_FILE" > "$SCOPE_FILE.tmp"
    mv "$SCOPE_FILE.tmp" "$SCOPE_FILE"

    echo "[+] Target removed."
}

# Check authorization
scope_check() {
    local target="${1,,}"
    local entry

    # Validate target format first
    validate_target "$target" || return 1

    # Check registered authorized targets
    while IFS= read -r entry; do

        [[ -z "$entry" || "$entry" == \#* ]] && continue

        entry="${entry,,}"

        # Exact match
        if [[ "$target" == "$entry" ]]; then
            return 0
        fi

        # Allow genuine subdomains of registered domains
        if [[ "$entry" =~ ^[a-z0-9.-]+\.[a-z]{2,63}$ ]]; then
            if [[ "$target" == *."$entry" ]]; then
                return 0
            fi
        fi

    done < "$SCOPE_FILE"

    return 1
}
# Main menu
scope_manager() {
    while true; do
        echo
        echo "========== SCOPE MANAGER =========="
        echo "1. Add authorized target"
        echo "2. View authorized targets"
        echo "3. Remove target"
        echo "4. Check target authorization"
        echo "0. Return"
        echo "==================================="

        read -rp "Select: " choice

        case "$choice" in
            1) scope_add ;;
            2) scope_list ;;
            3) scope_remove ;;
            4)
                read -rp "Enter target to check: " target
                if scope_check "$target"; then
                    echo "[+] AUTHORIZED TARGET"
                else
                    echo "[-] OUT OF SCOPE - TEST BLOCKED"
                fi
                ;;
            0) return ;;
            *) echo "Invalid option." ;;
        esac
    done
}
