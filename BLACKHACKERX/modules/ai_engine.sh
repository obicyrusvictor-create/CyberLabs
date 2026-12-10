#!/bin/bash

# =====================================================
# BLACKHACKERX AI ENGINE
# Shared analysis layer used by every module
# =====================================================

AI_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

source "$AI_DIR/config/ai_config.sh"

# The local model has a small context window (see config/Modelfile),
# so evidence is truncated before it is sent.
AI_MAX_EVIDENCE_CHARS="${AI_MAX_EVIDENCE_CHARS:-6000}"

# -----------------------------------------------------
# AVAILABILITY
# -----------------------------------------------------

ai_online() {
    command -v ollama >/dev/null 2>&1 &&
    curl -fsS --max-time 3 http://127.0.0.1:11434/api/tags >/dev/null 2>&1
}

ai_available() {
    if ! command -v ollama >/dev/null 2>&1; then
        echo "[!] Ollama is missing."
        return 1
    fi

    if ! curl -fsS --max-time 3 http://127.0.0.1:11434/api/tags >/dev/null 2>&1; then
        echo "[!] Ollama server is unavailable."
        return 1
    fi

    return 0
}

# -----------------------------------------------------
# PER-MODULE ANALYSIS INSTRUCTIONS
# -----------------------------------------------------

ai_kind_prompt() {

    case "${1:-generic}" in

        recon)
            printf '%s' "Review this passive reconnaissance output from an
authorized bug bounty program.

Identify:
- Interesting or non-production hosts.
- Naming patterns suggesting admin, staging, dev, test or internal services.
- Possible subdomain takeover candidates (dangling CNAME targets).
- Third-party or cloud infrastructure providers.
- The highest-value next enumeration steps, in priority order.

Do not invent hosts that are not in the evidence."
            ;;

        nmap)
            printf '%s' "Review this Nmap output from an authorized assessment.

Identify:
- Confirmed open ports and detected services with versions.
- Versions worth checking against public advisories.
- Potential security concerns supported by the evidence.
- Limitations of the scan.
- Defensive recommendations."
            ;;

        web)
            printf '%s' "Review this web security evidence from an authorized assessment.

Identify:
- Missing or weak security headers.
- Cookie attribute problems.
- Server and framework fingerprints.
- Anything that suggests a follow-up test.

Only state what the headers or output actually show."
            ;;

        dns)
            printf '%s' "Review this DNS and WHOIS evidence from an authorized assessment.

Identify:
- Hosting and mail providers in use.
- Infrastructure relationships worth noting.
- Anything that suggests a follow-up test.

Only state what the records actually show."
            ;;

        tls)
            printf '%s' "Review this TLS certificate evidence.

Identify:
- Certificate subject, issuer and validity window.
- Whether the certificate is expired or close to expiry.
- Weak or notable configuration choices visible in the output.
- Whether the certificate name matches the target."
            ;;

        vuln)
            printf '%s' "Review this vulnerability assessment output.

Identify:
- Confirmed open services and anything actionable.
- Findings that are supported by evidence versus things that need
  follow-up validation.
- Limitations of the assessment.
- Prioritised remediation steps."
            ;;

        report)
            printf '%s' "Write a short executive summary of this security report.

Cover scope, what was tested, the main observations and the top
recommended actions. Keep it factual and concise."
            ;;

        *)
            printf '%s' "Analyse this evidence.

Separate confirmed observations from hypotheses.
Identify potential security concerns, limitations and remediation."
            ;;
    esac
}

# -----------------------------------------------------
# ANALYSIS
# -----------------------------------------------------

ai_analyze_file() {

    local FILE="${1:-}"
    local KIND="${2:-generic}"

    if [[ -z "$FILE" || ! -f "$FILE" ]]; then
        echo "[!] Evidence unavailable."
        return 1
    fi

    ai_available || return 1

    local BODY NOTE="" SIZE
    SIZE=$(wc -c < "$FILE" | tr -d ' ')
    BODY=$(head -c "$AI_MAX_EVIDENCE_CHARS" "$FILE")

    if (( SIZE > AI_MAX_EVIDENCE_CHARS )); then
        NOTE="[NOTE: evidence truncated to the first ${AI_MAX_EVIDENCE_CHARS} bytes of ${SIZE}.]"
    fi

    echo
    echo "[+] Sending evidence to $AI_MODEL ..."
    echo

    ollama run "$AI_MODEL" \
"$AI_SYSTEM_PROMPT

$(ai_kind_prompt "$KIND")

$NOTE

EVIDENCE FILE: $(basename "$FILE")

$BODY"
}

# Ask the operator first. Used after every module.
offer_ai_analysis() {

    local FILE="${1:-}"
    local KIND="${2:-generic}"
    local ANS

    [[ -n "$FILE" && -f "$FILE" ]] || return 0

    if ! ai_online; then
        echo
        echo "[i] AI analysis skipped: Ollama is offline."
        return 0
    fi

    echo
    read -rp "Analyze this evidence with BLACKHACKERX AI? [y/N]: " ANS || return 0

    [[ "${ANS,,}" == "y" ]] || return 0

    ai_analyze_file "$FILE" "$KIND"
}

# -----------------------------------------------------
# AI MENU
# -----------------------------------------------------

ai_engine() {

    clear

    echo "======================================"
    echo "       BLACKHACKERX AI ENGINE"
    echo "======================================"

    if ! command -v ollama >/dev/null 2>&1; then
        echo "[!] Ollama is missing."
        return 1
    fi

    if ! curl -fsS --max-time 3 http://127.0.0.1:11434/api/tags >/dev/null; then
        echo "[!] Ollama server is unavailable."
        return 1
    fi

    echo "[+] AI MODEL: $AI_MODEL"
    echo "[+] AI STATUS: ONLINE"

    echo
    echo "1. Ask BLACKHACKERX"
    echo "2. Analyze evidence file"
    echo "0. Return"

    read -rp "BLACKHACKERX AI >> " OPTION

    case "$OPTION" in

        1)

            read -rp "Your question: " QUESTION

            ollama run "$AI_MODEL" \
                "$AI_SYSTEM_PROMPT

                USER QUESTION:
                $QUESTION"

            ;;

        2)

            read -rp "Evidence file: " FILE

            ai_analyze_file "$FILE" "generic"

            ;;

        0)
            return
            ;;

        *)
            echo "[!] Invalid selection."
            ;;

    esac
}

