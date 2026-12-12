#!/usr/bin/env bash
# sysinfo.sh: "Label<TAB>value" lines for Settings > About. Runs once when the page opens.
. /etc/os-release
row() { printf '%s\t%s\n' "$1" "$2"; }
human() { numfmt --to=iec --suffix=B "$1" 2>/dev/null || echo "$1"; }

row "OS" "${PRETTY_NAME:-$NAME}"
row "Kernel" "$(uname -r)"
row "Hyprland" "$(hyprctl version -j 2>/dev/null | jq -r '.tag // .version' 2>/dev/null || echo '?')"
row "Quickshell" "$(qs --version 2>/dev/null | head -n1 | sed -E 's/^[Qq]uickshell //; s/ \(revision ([0-9a-f]{7}).*/ (\1)/')"
row "CPU" "$(sed -n 's/^model name\s*: //p' /proc/cpuinfo | head -n1) ($(nproc) threads)"
row "GPU" "$(lspci 2>/dev/null | sed -n 's/.*\(VGA\|3D\|Display\)[^:]*: //p' | head -n1)"
mem_total=$(awk '/^MemTotal/ {print $2 * 1024}' /proc/meminfo)
mem_avail=$(awk '/^MemAvailable/ {print $2 * 1024}' /proc/meminfo)
row "Memory" "$(human $((mem_total - mem_avail))) / $(human "$mem_total")"
if [ -r /sys/block/zram0/disksize ] && [ "$(cat /sys/block/zram0/disksize)" != 0 ]; then
    zused=$(awk '{print $3}' /sys/block/zram0/mm_stat 2>/dev/null || echo 0)
    row "Zram" "$(human "$zused") / $(human "$(cat /sys/block/zram0/disksize)")"
fi
row "Disk (/)" "$(df -h --output=used,size / | awk 'NR==2 {print $1 " / " $2}')"
row "Uptime" "$(uptime -p | sed 's/^up //')"
row "Shell memory" "$(ps -o rss= -p "$PPID" | awk '{printf "%d MB", $1 / 1024}')"
repo="$(dirname "$(dirname "$(readlink -f "$0")")")"
row "rei" "$(git -C "$repo" log -1 --format='%h · %cs' 2>/dev/null || echo 'not a git checkout')"
