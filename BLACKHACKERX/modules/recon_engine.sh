#!/bin/bash

# =====================================================
# BLACKHACKERX RECON ENGINE
# Passive asset discovery for authorized bug bounty scopes
# =====================================================

RECON_DIR="${BASE:-.}/evidence/recon"
mkdir -p "$RECON_DIR"

# Bounded concurrency. Lower these if the target rate-limits you.
RECON_THREADS="${RECON_THREADS:-10}"
RECON_MAX_HOSTS="${RECON_MAX_HOSTS:-20000}"

# -----------------------------------------------------
# WORKERS (exported for xargs)
# -----------------------------------------------------

resolve_host() {
    local host="$1"
    local ip

    ip=$(dig +short +time=2 +tries=1 A "$host" 2>/dev/null |
         grep -E '^[0-9]{1,3}(\.[0-9]{1,3}){3}$' |
         head -n1)

    [[ -n "$ip" ]] && printf '%s %s\n' "$host" "$ip"

    return 0
}

probe_host() {
    local host="$1"
    local tdir="$2"
    local scheme code title f

    for scheme in https http; do

        f="$tdir/${host}.${scheme}"

        code=$(curl -sS -L \
            --connect-timeout 4 \
            --max-time 10 \
            --max-filesize 300000 \
            -o "$f" \
            -w '%{http_code}' \
            "$scheme://$host" </dev/null 2>/dev/null || true)

        if [[ -n "$code" && "$code" != "000" ]]; then

            title=$(grep -aio '<title[^>]*>[^<]*' "$f" 2>/dev/null |
                    head -n1 |
                    sed 's/<[^>]*>//I' |
                    tr -d '\r\n\t' |
                    cut -c1-80)

            printf '%s://%s [%s] %s\n' "$scheme" "$host" "$code" "$title"
            return 0
        fi

    done

    return 0
}

export -f resolve_host
export -f probe_host

# -----------------------------------------------------
# WILDCARD DNS DETECTION
# -----------------------------------------------------

wildcard_ip() {
    local domain="$1"
    local label
    label="bhx-$(head -c 6 /dev/urandom | od -An -tx1 | tr -d ' \n')"

    dig +short +time=2 +tries=1 A "${label}.${domain}" 2>/dev/null |
        grep -E '^[0-9]{1,3}(\.[0-9]{1,3}){3}$' |
        head -n1
}

# -----------------------------------------------------
# MAIN
# -----------------------------------------------------

recon_run() {

    echo
    echo "========== BLACKHACKERX RECON =========="

    read -rp "Enter target domain: " TARGET || return 1

    TARGET="${TARGET,,}"
    TARGET="${TARGET#\*.}"
    TARGET="${TARGET%.}"

    if ! scope_check "$TARGET"; then
        echo "[!] Target is not authorized or is excluded."
        return 1
    fi

    local DATE OUT
    DATE=$(date +%Y%m%d_%H%M%S)
    OUT="$RECON_DIR/${TARGET}_${DATE}"
    mkdir -p "$OUT"

    local TMPD
    TMPD=$(mktemp -d)
    # shellcheck disable=SC2064
    trap "rm -rf '$TMPD'" RETURN

    echo "[+] Authorized target: $TARGET"
    echo "[+] Starting passive discovery (threads: $RECON_THREADS)"

    echo "$TARGET" > "$OUT/subdomains.txt"

    if command -v subfinder >/dev/null 2>&1; then
        echo "    - subfinder"
        timeout 300 subfinder -d "$TARGET" -silent \
            >> "$OUT/subdomains.txt" 2>/dev/null || true
    fi

    if command -v assetfinder >/dev/null 2>&1; then
        echo "    - assetfinder"
        timeout 300 assetfinder --subs-only "$TARGET" \
            >> "$OUT/subdomains.txt" 2>/dev/null || true
    fi

    # Normalise, drop junk, dedupe
    tr 'A-Z' 'a-z' < "$OUT/subdomains.txt" |
        sed 's/^\*\.//; s/^\.//; s/\.$//; s/[[:space:]]//g' |
        grep -E '^[a-z0-9]([a-z0-9.-]*[a-z0-9])?$' |
        grep -E "\.${TARGET}\$|^${TARGET}\$" |
        sort -u > "$OUT/hosts.txt"

    local TOTAL
    TOTAL=$(wc -l < "$OUT/hosts.txt")

    if (( TOTAL > RECON_MAX_HOSTS )); then
        echo "[!] $TOTAL hosts exceeds cap ($RECON_MAX_HOSTS). Truncating."
        head -n "$RECON_MAX_HOSTS" "$OUT/hosts.txt" > "$OUT/hosts.tmp"
        mv "$OUT/hosts.tmp" "$OUT/hosts.txt"
        TOTAL=$RECON_MAX_HOSTS
    fi

    echo "[+] Unique in-scope hosts: $TOTAL"

    if (( TOTAL == 0 )); then
        echo "[!] No hosts discovered."
        return 1
    fi

    # ---- Wildcard check ----
    local WILD
    WILD=$(wildcard_ip "$TARGET")

    if [[ -n "$WILD" ]]; then
        echo "[!] Wildcard DNS detected: *.$TARGET -> $WILD"
        echo "    Resolved hosts pointing at this IP may be false positives."
    fi

    echo "[+] Resolving A records..."

    xargs -a "$OUT/hosts.txt" -I{} -P "$RECON_THREADS" \
        bash -c 'resolve_host "$@"' _ {} > "$OUT/resolved.txt" 2>/dev/null || true

    sort -u "$OUT/resolved.txt" -o "$OUT/resolved.txt"

    local RESOLVED
    RESOLVED=$(wc -l < "$OUT/resolved.txt")

    echo "[+] Resolving hosts: $RESOLVED"

    # ---- Per-host DNS detail (bounded sample) ----
    echo "[+] Collecting DNS detail (first 200 resolving hosts)..."

    head -n 200 "$OUT/resolved.txt" | awk '{print $1}' |
    while IFS= read -r HOST; do
        {
            echo "===== $HOST ====="
            dig +short +time=2 +tries=1 A "$HOST"
            dig +short +time=2 +tries=1 AAAA "$HOST"
            dig +short +time=2 +tries=1 MX "$HOST"
            dig +short +time=2 +tries=1 NS "$HOST"
        } >> "$OUT/dns_records.txt"
    done

    # ---- HTTP probing, resolving hosts only ----
    echo "[+] Probing HTTP/HTTPS on resolving hosts..."

    awk '{print $1}' "$OUT/resolved.txt" |
        xargs -P "$RECON_THREADS" -I{} \
        bash -c 'probe_host "$@"' _ {} "$TMPD" \
        > "$OUT/live_hosts.txt" 2>/dev/null || true

    sort -u "$OUT/live_hosts.txt" -o "$OUT/live_hosts.txt"

    local LIVE
    LIVE=$(wc -l < "$OUT/live_hosts.txt")

    echo
    echo "========== RECON COMPLETE =========="
    echo "Results:          $OUT"
    echo "Discovered:       $TOTAL"
    echo "Resolving:        $RESOLVED"
    echo "Live HTTP(S):     $LIVE"

    if [[ -n "$WILD" ]]; then
        echo "Wildcard DNS:     *.$TARGET -> $WILD"
    fi

    echo
    echo "--- Live endpoints ---"

    if (( LIVE > 0 )); then
        head -n 40 "$OUT/live_hosts.txt"
        (( LIVE > 40 )) && echo "... ($((LIVE - 40)) more in live_hosts.txt)"
    else
        echo "No responding HTTP endpoints found."
    fi

    # Compact bundle so the small local model gets signal, not 25k lines.
    {
        echo "TARGET: $TARGET"
        echo "DATE: $(date)"
        echo
        echo "TOTALS"
        echo "discovered_hosts: $TOTAL"
        echo "resolving_hosts: $RESOLVED"
        echo "live_http_hosts: $LIVE"

        if [[ -n "$WILD" ]]; then
            echo "wildcard_dns: *.$TARGET -> $WILD"
        fi

        echo
        echo "=== LIVE ENDPOINTS ==="

        if [[ -s "$OUT/live_hosts.txt" ]]; then
            cat "$OUT/live_hosts.txt"
        else
            echo "none"
        fi

        echo
        echo "=== RESOLVED HOSTS (host ip) ==="

        if [[ -s "$OUT/resolved.txt" ]]; then
            head -n 300 "$OUT/resolved.txt"
        else
            echo "none"
        fi

    } > "$OUT/summary.txt"

    echo
    echo "Files: subdomains.txt hosts.txt resolved.txt dns_records.txt live_hosts.txt summary.txt"

    offer_ai_analysis "$OUT/summary.txt" "recon"
}

