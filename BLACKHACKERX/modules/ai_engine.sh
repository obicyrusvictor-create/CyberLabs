#!/bin/bash

AI_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

source "$AI_DIR/config/ai_config.sh"

ai_engine() {

    clear

    echo "======================================"
    echo "       BLACKHACKERX AI ENGINE"
    echo "======================================"

    if ! command -v ollama >/dev/null 2>&1; then
        echo "[!] Ollama is missing."
        return 1
    fi

    if ! curl -fsS http://127.0.0.1:11434/api/tags >/dev/null; then
        echo "[!] Ollama server is unavailable."
        return 1
    fi

    echo "[+] AI MODEL: $AI_MODEL"
    echo "[+] AI STATUS: ONLINE"

    echo
    echo "1. Ask BLACKHACKERX"
    echo "2. Analyze evidence"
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

            if [[ ! -f "$FILE" ]]; then
                echo "[!] Evidence file not found."
                return 1
            fi

            if [[ ! "$FILE" =~ ^"$AI_DIR/evidence/" ]]; then
                echo "[!] Only project evidence files are accepted."
                return 1
            fi

            echo "[+] Analyzing evidence..."

            ollama run "$AI_MODEL" \
                "$AI_SYSTEM_PROMPT

                Analyze the following evidence.
                Separate verified observations from hypotheses.

                $(cat "$FILE")"

            ;;

        0)
            return
            ;;

        *)
            echo "[!] Invalid selection."
            ;;

    esac
}
ai_analyze_file() {

    local FILE="$1"

    if [[ ! -f "$FILE" ]]; then
        echo "[!] Evidence unavailable."
        return 1
    fi

    echo "[+] Sending Nmap evidence to Qwen..."

    ollama run "$AI_MODEL" \
    "$AI_SYSTEM_PROMPT

    Analyze this Nmap evidence.

    Identify:
    - Confirmed open ports.
    - Detected services.
    - Potential security concerns.
    - Limitations of the scan.
    - Defensive recommendations.

    Never invent vulnerabilities.

    EVIDENCE:
    $(cat "$FILE")"
}
