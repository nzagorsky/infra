#!/usr/bin/env bash
set -euo pipefail

ip=$2
desktop=$3
ui=$4
status=0

ssh -4 "$1" 'xargs pacman -Q' < packages.txt || status=1
ssh -4 "$1" 'bash -s -- check' < kde.sh || status=1
ssh -4 "$1" 'bash -s' <<'EOF' || status=1
status=0
service() {
    echo "$1:"
    systemctl is-enabled "$@" || status=1
    systemctl is-active "$@" || status=1
}
service caddy
service ufw
service app-dev.lizardbyte.app.Sunshine.service --user
if ! journalctl --user -u app-dev.lizardbyte.app.Sunshine.service --invocation=0 \
    -o cat --no-pager | grep -E 'Found H\.264 encoder:.*(vulkan|vaapi|nvenc|qsv)'; then
    echo "No hardware H.264 encoder in Sunshine's startup log" >&2
    status=1
fi
if [[ ! -w /dev/uinput ]]; then
    echo "Sunshine cannot access /dev/uinput" >&2
    status=1
fi
exit "$status"
EOF

if [[ $(dig +short "$desktop" A) != "$ip" || $(dig +short "$ui" CNAME) != "$desktop." ]]; then
    echo "Expected DNS: $ui -> $desktop -> $ip" >&2
    exit 1
fi
echo "DNS OK: $ui -> $desktop -> $ip"
if curl -fsS --max-time 5 "http://$desktop:47989/serverinfo" | grep -q 'status_code="200"'; then
    echo "Moonlight endpoint OK"
else
    echo "Sunshine unreachable at $desktop:47989" >&2
    status=1
fi
curl -sS --max-time 5 -o /dev/null -w '%{http_code}\n' "https://$ui/" |
    grep -Ex '200|30[1278]|401' >/dev/null || { echo "HTTPS failed: $ui" >&2; exit 1; }
echo "HTTPS OK: https://$ui"
exit "$status"
