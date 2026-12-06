#!/bin/bash

# =====================================================
# BLACKHACKERX AI
# CYBERLABS ADVANCED SECURITY FRAMEWORK
# Developer: Black Hackerx
# Version: 1.0
# Platform: Kali Linux
# =====================================================

set -Eeuo pipefail

VERSION="1.0"
BASE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$BASE/modules/scope_manager.sh"
source "$BASE/modules/vulnerability_engine.sh"
source "$BASE/modules/ai_engine.sh"
EVIDENCE="$BASE/evidence"
REPORTS="$BASE/reports"
LOGS="$BASE/logs"
source "$BASE/modules/nmap_intelligence.sh"
TIMESTAMP=$(date +"%Y%m%d_%H%M%S")
SESSION="$EVIDENCE/session_$TIMESTAMP"

mkdir -p "$SESSION" "$REPORTS" "$LOGS"

LOGFILE="$LOGS/blackhackerx.log"

exec > >(tee -a "$LOGFILE") 2>&1

# COLORS

RED='\033[1;31m'
GREEN='\033[1;32m'
CYAN='\033[1;36m'
YELLOW='\033[1;33m'
WHITE='\033[1;37m'
RESET='\033[0m'

# =====================================================
# DISPLAY
# =====================================================

banner() {

clear

echo -e "${RED}"
echo "██████╗ ██╗      █████╗  ██████╗██╗  ██╗"
echo "██╔══██╗██║     ██╔══██╗██╔════╝██║ ██╔╝"
echo "██████╔╝██║     ███████║██║     █████╔╝"
echo "██╔══██╗██║     ██╔══██║██║     ██╔═██╗"
echo "██████╔╝███████╗██║  ██║╚██████╗██║  ██╗"
echo "╚═════╝ ╚══════╝╚═╝  ╚═╝ ╚═════╝╚═╝  ╚═╝"
echo -e "${RESET}"

echo -e "${CYAN}"
echo "        BLACKHACKERX AI"
echo "    CYBERLABS SECURITY FRAMEWORK"
echo -e "${RESET}"

echo "=================================================="
echo -e "${GREEN} Version: $VERSION${RESET}"
echo " Session: $TIMESTAMP"
echo " Evidence: $SESSION"
echo "=================================================="

}

# =====================================================
# EVIDENCE ENGINE
# =====================================================

save_evidence() {

local NAME="$1"

local FILE="$SESSION/${NAME}_${TIMESTAMP}.txt"

echo "[+] Saving evidence..."

cat > "$FILE"

echo -e "${GREEN}[+] Evidence saved: $FILE${RESET}"

}

# =====================================================
# DEPENDENCY CHECK
# =====================================================

check_dependencies() {

echo -e "${CYAN}[+] Checking security tools...${RESET}"

TOOLS=(nmap curl dig whois openssl python3)

for TOOL in "${TOOLS[@]}"; do

    if command -v "$TOOL" >/dev/null 2>&1; then
        echo -e "${GREEN}[AVAILABLE] $TOOL${RESET}"
    else
        echo -e "${RED}[MISSING] $TOOL${RESET}"
    fi

done

}

# =====================================================
# TARGET VALIDATION
# =====================================================

get_target() {

echo

read -rp "Enter authorized target domain/IP: " TARGET

if [[ -z "$TARGET" ]]; then
    echo "[!] Target cannot be empty."
    return 1
fi

if [[ "$TARGET" =~ [^a-zA-Z0-9._:-] ]]; then
    echo "[!] Invalid target format."
    return 1
fi

echo
echo "[!] Active testing requires explicit authorization."
read -rp "Confirm authorization (YES): " CONFIRM

if [[ "$CONFIRM" != "YES" ]]; then
    echo "[!] Operation cancelled."
    return 1
fi

}

# =====================================================
# 01 NETWORK INTELLIGENCE
# =====================================================

network_intelligence() {

get_target || return

echo -e "${CYAN}[+] NETWORK INTELLIGENCE${RESET}"

{
echo "TARGET: $TARGET"
echo "DATE: $(date)"
echo

echo "========== DNS =========="
dig "$TARGET" A
dig "$TARGET" MX
dig "$TARGET" NS

echo
echo "========== WHOIS =========="
whois "$TARGET"

} 2>&1 | save_evidence "network_intelligence"

}

# =====================================================
# 02 PORT SCANNER
# =====================================================

port_scanner() {

get_target || return

echo -e "${CYAN}[+] NMAP SECURITY SCAN${RESET}"

nmap -sV -T3 --top-ports 100 "$TARGET" \
    -oN "$SESSION/nmap_$TIMESTAMP.txt"

echo -e "${GREEN}[+] Scan completed.${RESET}"

}

# =====================================================
# 03 WEB SECURITY
# =====================================================

web_security() {

get_target || return

echo -e "${CYAN}[+] WEB SECURITY ANALYSIS${RESET}"

local URL="https://$TARGET"

if ! curl -fsSI --max-time 15 "$URL" \
    -o "$SESSION/http_headers.txt"; then

    echo "[!] HTTPS request failed."
    return 1

fi

echo "========== HTTP HEADERS =========="

cat "$SESSION/http_headers.txt"

echo
echo "========== WEB TECHNOLOGIES =========="

if command -v whatweb >/dev/null 2>&1; then
    whatweb "$URL"
else
    echo "WhatWeb is not installed."
fi

echo
echo "========== TLS CERTIFICATE =========="

echo | openssl s_client \
    -connect "$TARGET:443" \
    -servername "$TARGET" 2>/dev/null |
    openssl x509 -noout -subject -issuer -dates

}

# =====================================================
# 04 TLS ANALYZER
# =====================================================

tls_analyzer() {

get_target || return

echo -e "${CYAN}[+] TLS ANALYSIS${RESET}"

{
echo "TARGET: $TARGET"
echo "DATE: $(date)"

echo | openssl s_client \
    -connect "$TARGET:443" \
    -servername "$TARGET" 2>/dev/null |
    openssl x509 -noout -text

} 2>&1 | save_evidence "tls_analysis"

}

# =====================================================
# 05 AI ASSISTANT
# =====================================================

ai_assistant() {

echo -e "${CYAN}[+] BLACKHACKERX AI${RESET}"

if ! command -v ollama >/dev/null 2>&1; then

    echo -e "${RED}[!] Ollama is not installed.${RESET}"
    return 1

fi

echo
ollama list

echo

read -rp "Enter installed AI model: " MODEL

if [[ -z "$MODEL" ]]; then
    echo "[!] Model name required."
    return 1
fi

echo
echo "1. Analyze latest evidence"
echo "2. Ask cybersecurity question"

read -rp "Select: " OPTION

case "$OPTION" in

1)

LATEST=$(find "$EVIDENCE" -type f -name "*.txt" \
    -printf '%T@ %p\n' |
    sort -nr |
    head -n 1 |
    cut -d' ' -f2-)

if [[ -z "$LATEST" ]]; then
    echo "[!] No evidence available."
    return 1
fi

PROMPT="You are a defensive cybersecurity analyst.
Analyze this evidence.
Identify observations, potential risks,
limitations and recommended remediation.
Do not invent findings.

$(cat "$LATEST")"

;;

2)

read -rp "Ask AI: " QUESTION

PROMPT="$QUESTION"

;;

*)

echo "[!] Invalid option."
return 1

;;

esac

echo
echo -e "${GREEN}[+] AI ANALYSIS${RESET}"

ollama run "$MODEL" "$PROMPT"

}

# =====================================================
# 06 EVIDENCE MANAGER
# =====================================================

evidence_manager() {

echo -e "${CYAN}[+] EVIDENCE MANAGER${RESET}"

echo

find "$EVIDENCE" -type f -printf '%TY-%Tm-%Td %TH:%TM %p\n'

echo

}

# =====================================================
# 07 REPORT GENERATOR
# =====================================================

report_generator() {

local REPORT="$REPORTS/report_$TIMESTAMP.txt"

{

echo "======================================"
echo " BLACKHACKERX AI SECURITY REPORT"
echo "======================================"

echo "Generated: $(date)"
echo "Operator: Black Hackerx"
echo "Platform: Kali Linux"

echo
echo "SYSTEM INFORMATION"

uname -a

echo
echo "EVIDENCE FILES"

find "$EVIDENCE" -type f

echo
echo "======================================"
echo " END OF REPORT"
echo "======================================"

} > "$REPORT"

echo -e "${GREEN}[+] Report generated: $REPORT${RESET}"

}

# =====================================================
# MAIN MENU
# =====================================================

main_menu() {

while true; do

banner

echo
echo -e "${WHITE} [01] Network Intelligence${RESET}"
echo -e "${WHITE} [02] Port Scanner${RESET}"
echo -e "${WHITE} [03] Web Security Analysis${RESET}"
echo -e "${WHITE} [04] SSL/TLS Analyzer${RESET}"
echo -e "${WHITE} [05] AI Security Assistant${RESET}"
echo -e "${WHITE} [06] Evidence Manager${RESET}"
echo -e "${WHITE} [07] Generate Security Report${RESET}"
echo -e "${WHITE} [08] Check Dependencies${RESET}"
echo -e "${WHITE}[09] Nmap AI Intelligence"
echo -e "${WHITE} [10] Program Scope Manager"
echo -e "${WHITE} [12] Vulnerability Assessment"
echo -e "${RED} [00] Exit${RESET}"


echo "=================================================="

read -rp "BLACKHACKERX >> " CHOICE

case "$CHOICE" in

01) network_intelligence ;;
02) port_scanner ;;
03) web_security ;;
04) tls_analyzer ;;
05) ai_assistant ;;
06) evidence_manager ;;
07) report_generator ;;
08) check_dependencies ;;
09) nmap_intelligence ;;
10) scope_manager ;;
12) vulnerability_engine ;;
00) exit 0 ;;

*) echo "[!] Invalid selection." ;;

esac

echo
read -rp "Press ENTER to continue..."

done

}

main_menu
