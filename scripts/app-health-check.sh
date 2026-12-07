#!/usr/bin/env bash

set -u

URL="${1:-http://127.0.0.1:4499/}"
TIMEOUT="${TIMEOUT:-10}"

echo "======================================"
echo "       APPLICATION HEALTH CHECK"
echo "======================================"
echo "Target URL: $URL"
echo "Date:       $(date)"
echo

if ! command -v curl >/dev/null 2>&1; then
    echo "ERROR: curl is not installed."
    exit 2
fi

HTTP_STATUS=$(curl -sS -o /dev/null \
    -w "%{http_code}" \
    --connect-timeout 5 \
    --max-time "$TIMEOUT" \
    "$URL" 2>/dev/null) || HTTP_STATUS="000"

if [[ "$HTTP_STATUS" == "200" ]]; then
    echo "STATUS: HEALTHY"
    echo "HTTP Status: $HTTP_STATUS"
    echo "Application is responding successfully."
    exit 0
else
    echo "STATUS: UNHEALTHY"
    echo "HTTP Status: $HTTP_STATUS"
    echo "Application is unavailable or returned an unexpected response."
    exit 1
fi
