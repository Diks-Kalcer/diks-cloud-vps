
#!/bin/bash
# banner.sh — Diks VPS SSH Login Banner

# Hostname
HOSTNAME=$(hostname -s 2>/dev/null || echo "-")

# CPU model
CPU_MODEL=$(grep -m1 'model name' /proc/cpuinfo 2>/dev/null | cut -d: -f2 | sed 's/^ *//' | sed 's/  */ /g')
[ -z "$CPU_MODEL" ] && CPU_MODEL="-"

# CPU cores
CORES=$(nproc 2>/dev/null || echo 1)

# CPU usage
read_cpu() {
    awk '/^cpu / {
        idle=$5+$6
        total=0
        for(i=2;i<=NF;i++) total+=$i
        print idle, total
    }' /proc/stat
}

read1=$(read_cpu)
sleep 1
read2=$(read_cpu)

idle1=$(echo "$read1" | awk '{print $1}')
total1=$(echo "$read1" | awk '{print $2}')
idle2=$(echo "$read2" | awk '{print $1}')
total2=$(echo "$read2" | awk '{print $2}')

CPU_PCT=$(awk -v i1="$idle1" -v t1="$total1" \
    -v i2="$idle2" -v t2="$total2" \
    'BEGIN {
        di=i2-i1
        dt=t2-t1
        printf "%d", dt>0 ? (1-di/dt)*100 : 0
    }')

# RAM usage (MiB)
MEM_TOTAL_KB=$(awk '/^MemTotal:/ {print $2}' /proc/meminfo)
MEM_AVAIL_KB=$(awk '/^MemAvailable:/ {print $2}' /proc/meminfo)

MEM_TOTAL_KB=${MEM_TOTAL_KB:-0}
MEM_AVAIL_KB=${MEM_AVAIL_KB:-0}

RAM_TOTAL=$((MEM_TOTAL_KB / 1024))
RAM_USED=$(((MEM_TOTAL_KB - MEM_AVAIL_KB) / 1024))

RAM_PCT=$(awk -v used="$RAM_USED" -v total="$RAM_TOTAL" \
    'BEGIN {
        printf "%d", total>0 ? used/total*100 : 0
    }')

# Disk
DISK_LINE=$(df -h / 2>/dev/null | tail -1)

DISK_USED=$(echo "$DISK_LINE" | awk '{print $3}')
DISK_TOTAL=$(echo "$DISK_LINE" | awk '{print $2}')
DISK_PCT=$(echo "$DISK_LINE" | awk '{gsub(/%/,"",$5); print $5+0}')

DISK_USED=${DISK_USED:-"-"}
DISK_TOTAL=${DISK_TOTAL:-"-"}
DISK_PCT=${DISK_PCT:-0}

# Load average
LOAD=$(awk '{print $1, $2, $3}' /proc/loadavg 2>/dev/null)
LOAD=${LOAD:-"-"}

# Uptime
UP_SEC=$(awk '{printf "%d", $1}' /proc/uptime 2>/dev/null)
UP_SEC=${UP_SEC:-0}

UP_D=$((UP_SEC / 86400))
UP_H=$(((UP_SEC % 86400) / 3600))
UP_M=$(((UP_SEC % 3600) / 60))

UPTIME_STR=""

[ "$UP_D" -gt 0 ] && UPTIME_STR="${UPTIME_STR}${UP_D} days, "
[ "$UP_H" -gt 0 ] && UPTIME_STR="${UPTIME_STR}${UP_H} hours, "
[ "$UP_M" -gt 0 ] && UPTIME_STR="${UPTIME_STR}${UP_M} minutes"

UPTIME_STR=${UPTIME_STR%, }
[ -z "$UPTIME_STR" ] && UPTIME_STR="< 1 minute"

# OS
OS_NAME=$(
    . /etc/os-release 2>/dev/null
    printf '%s' "${PRETTY_NAME:-}"
)
[ -z "$OS_NAME" ] && OS_NAME="-"

# Node version
NODE_VER=$(node --version 2>/dev/null || echo "-")

# IP address
IP_ADDR=$(hostname -I 2>/dev/null | awk '{print $1}')
[ -z "$IP_ADDR" ] && IP_ADDR="-"

# Progress bar (Bash only)
pbar() {
    local pct=$1
    local len=${2:-14}
    local filled rest full empty

    (( pct < 0 )) && pct=0
    (( pct > 100 )) && pct=100

    filled=$(((pct * len + 50) / 100))
    rest=$((len - filled))

    printf -v full '%*s' "$filled" ''
    printf -v empty '%*s' "$rest" ''

    printf '%s%s' "${full// /█}" "${empty// /░}"
}

LEN=14

# ==============================
# DIKS VPS BANNER
# ==============================

echo ""
echo "░█▀▄░▀█▀░█░█░█▀▀░░░█░█░█▀█░█▀▀"
echo "░█░█░░█░░█▀▄░▀▀█░░░▀▄▀░█▀▀░▀▀█"
echo "░▀▀░░▀▀▀░▀░▀░▀▀▀░░░░▀░░▀░░░▀▀▀"
echo ""
echo "  ● ONLINE  $HOSTNAME"
echo ""
echo "┌─ SPEK MESIN ──────────────────────────"
echo "  proc   $CPU_MODEL"
printf "  cpu    %s %d%% %d core\n" "$(pbar "$CPU_PCT" "$LEN")" "$CPU_PCT" "$CORES"
printf "  ram    %s %d%% %d/%d MiB\n" "$(pbar "$RAM_PCT" "$LEN")" "$RAM_PCT" "$RAM_USED" "$RAM_TOTAL"
printf "  disk   %s %d%% %s/%s\n" "$(pbar "$DISK_PCT" "$LEN")" "$DISK_PCT" "$DISK_USED" "$DISK_TOTAL"
echo "  load   $LOAD"
echo "  uptime $UPTIME_STR"
echo "├─ KONEKSI ─────────────────────────────"
echo "  os     $OS_NAME"
echo "  node   $NODE_VER"
echo "  ip     $IP_ADDR"
echo "└──────────────────────────────────────────"
echo ""
