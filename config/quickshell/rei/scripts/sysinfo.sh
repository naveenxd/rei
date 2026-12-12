#!/usr/bin/env bash
# sysinfo.sh: "Label<TAB>value" lines for Settings > About. Runs once when the page opens.
# "%"-suffixed labels (Memory%, Zram%, Disk%) carry 0..1 fractions for usage bars, not for display.
. /etc/os-release
row() { printf '%s\t%s\n' "$1" "$2"; }
human() { numfmt --to=iec --suffix=B "$1" 2>/dev/null || echo "$1"; }

row "OS" "${PRETTY_NAME:-$NAME}"
row "Host" "$(cat /etc/hostname 2>/dev/null || uname -n)"
row "User" "$USER"
row "Kernel" "$(uname -r)"
row "Hyprland" "$(hyprctl version -j 2>/dev/null | jq -r '.tag // .version' 2>/dev/null || echo '?')"
row "Quickshell" "$(qs --version 2>/dev/null | head -n1 | sed -E 's/^[Qq]uickshell //; s/ \(revision ([0-9a-f]{7}).*/ (\1)/')"
row "CPU" "$(sed -n 's/^model name\s*: //p' /proc/cpuinfo | head -n1) ($(nproc) threads)"
row "GPU" "$(lspci 2>/dev/null | sed -n 's/.*\(VGA\|3D\|Display\)[^:]*: //p' | head -n1)"
mem_total=$(awk '/^MemTotal/ {print $2 * 1024}' /proc/meminfo)
mem_avail=$(awk '/^MemAvailable/ {print $2 * 1024}' /proc/meminfo)
row "Memory" "$(human $((mem_total - mem_avail))) / $(human "$mem_total")"
row "Memory%" "$(awk -v u=$((mem_total - mem_avail)) -v t="$mem_total" 'BEGIN {printf "%.3f", u / t}')"
if [ -r /sys/block/zram0/disksize ] && [ "$(cat /sys/block/zram0/disksize)" != 0 ]; then
    zused=$(awk '{print $3}' /sys/block/zram0/mm_stat 2>/dev/null || echo 0)
    zsize=$(cat /sys/block/zram0/disksize)
    row "Zram" "$(human "$zused") / $(human "$zsize")"
    row "Zram%" "$(awk -v u="$zused" -v t="$zsize" 'BEGIN {printf "%.3f", u / t}')"
fi
row "Disk" "$(df -h --output=used,size / | awk 'NR==2 {print $1 " / " $2}')"
row "Disk%" "$(df --output=pcent / | awk 'NR==2 {gsub(/[ %]/, ""); printf "%.3f", $1 / 100}')"
row "Uptime" "$(uptime -p | sed 's/^up //')"
row "Shell memory" "$(ps -o rss= -p "$PPID" | awk '{printf "%d MB", $1 / 1024}')"
