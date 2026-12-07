#!/usr/bin/env bash

set -u

# Configurable alert thresholds
CPU_THRESHOLD="${CPU_THRESHOLD:-80}"
MEMORY_THRESHOLD="${MEMORY_THRESHOLD:-80}"
DISK_THRESHOLD="${DISK_THRESHOLD:-80}"
PROCESS_THRESHOLD="${PROCESS_THRESHOLD:-300}"

ALERTS=0

echo "======================================"
echo "       SYSTEM HEALTH MONITOR"
echo "======================================"
echo "Hostname: $(hostname)"
echo "Date:     $(date)"
echo

# Measure CPU usage
read_cpu_stats() {
    awk '/^cpu / {
        idle = $5 + $6
        total = 0

        for (i = 2; i <= NF; i++) {
            total += $i
        }

        print total, idle
    }' /proc/stat
}

read -r TOTAL1 IDLE1 < <(read_cpu_stats)
sleep 1
read -r TOTAL2 IDLE2 < <(read_cpu_stats)

TOTAL_DIFF=$((TOTAL2 - TOTAL1))
IDLE_DIFF=$((IDLE2 - IDLE1))

if (( TOTAL_DIFF > 0 )); then
    CPU_USAGE=$(awk -v total="$TOTAL_DIFF" -v idle="$IDLE_DIFF" \
        'BEGIN { printf "%.1f", (total - idle) * 100 / total }')
else
    CPU_USAGE=0
fi

# Measure memory usage
MEMORY_USAGE=$(free | awk '/Mem:/ {
    if ($2 > 0)
        printf "%.1f", ($3 / $2) * 100
    else
        print 0
}')

# Measure root filesystem disk usage
DISK_USAGE=$(df -P / | awk 'NR==2 {
    gsub("%", "", $5)
    print $5
}')

# Count running processes
PROCESS_COUNT=$(ps -e --no-headers | wc -l)

# Display system metrics
echo "CPU Usage:       ${CPU_USAGE}%"
echo "Memory Usage:    ${MEMORY_USAGE}%"
echo "Root Disk Usage: ${DISK_USAGE}%"
echo "Process Count:   ${PROCESS_COUNT}"
echo
echo "--------------- ALERTS ----------------"

# Compare metrics against configured thresholds
check_threshold() {
    local name="$1"
    local value="$2"
    local threshold="$3"

    if awk -v value="$value" -v threshold="$threshold" \
        'BEGIN { exit !(value >= threshold) }'; then

        echo "WARNING: ${name} is at ${value} (threshold: ${threshold})"
        ALERTS=$((ALERTS + 1))
    else
        echo "OK: ${name} is within acceptable limits."
    fi
}

check_threshold "CPU usage" "$CPU_USAGE" "$CPU_THRESHOLD"
check_threshold "Memory usage" "$MEMORY_USAGE" "$MEMORY_THRESHOLD"
check_threshold "Disk usage" "$DISK_USAGE" "$DISK_THRESHOLD"
check_threshold "Process count" "$PROCESS_COUNT" "$PROCESS_THRESHOLD"

echo
echo "----------------------------------------"

# Return appropriate exit status
if (( ALERTS > 0 )); then
    echo "RESULT: ${ALERTS} WARNING(S) DETECTED"
    echo "======================================"
    exit 1
else
    echo "RESULT: SYSTEM HEALTHY"
    echo "======================================"
    exit 0
fi
