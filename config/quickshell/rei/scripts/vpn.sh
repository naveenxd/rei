#!/usr/bin/env bash
# vpn.sh [status|toggle]: on-demand VPN for the Control Center.
# Backend: whichever of warp-cli / tailscale is connected, else warp-cli, else tailscale.
# Prints "<backend> on|off", or "none" when neither is installed.
# toggle starts the backend daemon if needed (polkit prompt), so it need not run at boot.
set -u

ts_on()   { tailscale status --json 2>/dev/null | jq -e '.BackendState == "Running"' >/dev/null; }
warp_on() { warp-cli status 2>/dev/null | grep -q '^Status update: Connected'; }
has()     { command -v "$1" >/dev/null; }

backend=none on=0
if has warp-cli && warp_on; then backend=warp on=1
elif has tailscale && ts_on; then backend=tailscale on=1
elif has warp-cli; then backend=warp
elif has tailscale; then backend=tailscale
fi

fail() {
    notify-send -a VPN "VPN: $backend failed" "$1"
    echo "$backend $([ $on = 1 ] && echo on || echo off)"
    exit 1
}

if [ "${1:-status}" = toggle ] && [ "$backend" != none ]; then
    if [ "$backend" = tailscale ]; then
        if [ $on = 1 ]; then out=$(tailscale down 2>&1) || fail "$out"
        else
            systemctl is-active -q tailscaled || systemctl start tailscaled || fail "could not start tailscaled"
            out=$(tailscale up 2>&1) || fail "$out
(one-time fix: sudo tailscale set --operator=\$USER)"
        fi
    else
        if [ $on = 1 ]; then out=$(warp-cli disconnect 2>&1) || fail "$out"
        else
            systemctl is-active -q warp-svc || systemctl start warp-svc || fail "could not start warp-svc"
            out=$(warp-cli connect 2>&1) || fail "$out"
        fi
    fi
    on=$((1 - on))
fi

[ "$backend" = none ] && echo none || echo "$backend $([ $on = 1 ] && echo on || echo off)"
