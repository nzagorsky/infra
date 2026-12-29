#!/usr/bin/env bash
set -euo pipefail

iface=$2
lan=$3
printf 'INTERFACE=%s\nLAN=%s\n' "$iface" "$lan" >> caddy.env
firewall=$(LC_ALL=C ufw status verbose)
if [[ $firewall != *"Status: active"* || $firewall != *"Default: deny (incoming)"* ]]; then
    echo "Expected active UFW with incoming traffic denied by default" >&2
    exit 1
fi

binary=/usr/local/bin/caddy
if [[ ! -x $binary || $1 == update ]]; then
    curl -fsSL 'https://caddyserver.com/api/download?os=linux&arch=amd64&p=github.com/caddy-dns/cloudflare&p=github.com/mholt/caddy-dynamicdns' -o caddy
    chmod +x caddy
    binary=./caddy
fi
"$binary" validate --config Caddyfile --envfile caddy.env

# Put the LAN exception and explicit deny ahead of broader UFW rules.
lan_only() {
    ufw prepend deny to any port "$2" proto "$1"
    ufw prepend allow in on "$iface" from "$lan" to any port "$2" proto "$1"
}
lan_only tcp 443,47984,47989,48010
lan_only udp 47998:48000,48002,48010

mapfile -t packages < packages.txt
pacman -S --needed --noconfirm "${packages[@]}"

changes=$(
    set -e
    install -DCv -m 644 Caddyfile /etc/caddy/Caddyfile
    install -DCv -m 600 caddy.env /etc/caddy/caddy.env
    install -DCv -m 644 caddy.service /etc/systemd/system/caddy.service
    if [[ -f caddy ]]; then install -DCv -m 755 caddy /usr/local/bin/caddy; fi
)
if [[ -n $changes ]]; then
    systemctl daemon-reload
    systemctl try-restart caddy
fi
systemctl enable --now caddy
bash kde.sh login "$4"
