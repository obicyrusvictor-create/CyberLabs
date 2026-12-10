#!/bin/bash

# BLACKHACKERX NMAP INTELLIGENCE
# CYBERLABS

nmap_intelligence() {

    clear

    echo "======================================"
    echo "      NMAP SECURITY INTELLIGENCE"
    echo "======================================"

    if ! command -v nmap >/dev/null 2>&1; then
        echo "[!] Nmap is not installed."
        return 1
    fi

    mkdir -p "$BASE/evidence"

    read -rp "Authorized lab target IP: " TARGET

    if [[ ! "$TARGET" =~ ^[0-9]+\.[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
        echo "[!] Enter a valid IPv4 address."
        return 1
    fi

    echo
    echo "[!] Only scan systems you own or are authorized to test."
    read -rp "Confirm authorization (YES): " CONFIRM

    [[ "$CONFIRM" == "YES" ]] || return 1

    FILE="$BASE/evidence/nmap_$(date +%Y%m%d_%H%M%S).txt"

    echo "[+] Starting Nmap assessment..."

    if ! nmap -sV -T3 --top-ports 100 \
        "$TARGET" -oN "$FILE"; then

        echo "[!] Scan failed."
        return 1
    fi

    echo
    echo "[+] Scan evidence saved:"
    echo "$FILE"

    echo
    echo "1. Analyze with BLACKHACKERX AI"
    echo "0. Return"

    read -rp "Select: " OPTION

    case "$OPTION" in

        1)
            ai_analyze_file "$FILE" "nmap"
            ;;

        0)
            return
            ;;

        *)
            echo "[!] Invalid selection."
            ;;

    esac
}
