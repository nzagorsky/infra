#!/usr/bin/env bash
set -euo pipefail
action=$1
host=$2

preflight() {
    : "${BASE_DOMAIN:?Set BASE_DOMAIN}"
    : "${DESKTOP_RECORD:?Set DESKTOP_RECORD in .env}" "${SUNSHINE_RECORD:?Set SUNSHINE_RECORD in .env}"
    local tools=(ssh curl)
    if [[ $action == check ]]; then
        tools+=(dig)
    else
        : "${CLOUDFLARE_DDNS_KEY:?Set CLOUDFLARE_DDNS_KEY}"
        tools+=(scp jq)
    fi
    for tool in "${tools[@]}"; do
        command -v "$tool" >/dev/null || { echo "Missing local tool: $tool" >&2; exit 1; }
    done
    if [[ $action != check && $action != preflight && ! -t 0 ]]; then
        echo "Run make in a terminal for the root password prompt" >&2
        exit 1
    fi

    # Trust only a single physical LAN directly connecting both SSH endpoints.
    ssh -4 -o ConnectTimeout=8 "$host" bash -se -- "$action" <<'EOF'
read -r client _ server _ <<< "$SSH_CONNECTION"
mapfile -t routes < <(ip -4 route show scope link proto kernel match "$client")
read -r lan _ iface _ src _ <<< "${routes[0]}"
if [[ ${#routes[@]} != 1 || $src != "$server" || ! -e /sys/class/net/$iface/device ]]; then
    echo "Expected one directly connected physical LAN for SSH" >&2
    exit 1
fi
if [[ $1 != check ]]; then
    for tool in su pacman curl systemctl mktemp; do
        command -v "$tool" >/dev/null || { echo "Missing remote tool: $tool" >&2; exit 1; }
    done
    systemctl is-active --quiet ufw || { echo "UFW must be active before provisioning" >&2; exit 1; }
fi
echo "$server $iface $lan"
EOF
}

# Caddy manages the A record. Only the stable alias needs bootstrapping.
cloudflare() {
    printf 'Authorization: Bearer %s\n' "$CLOUDFLARE_DDNS_KEY" |
        curl -fsS -H @- "https://api.cloudflare.com/client/v4/zones$1" "${@:2}" |
        jq -ec '.result'
}

network=$(preflight)
read -r ip iface lan <<< "$network"
name="$SUNSHINE_RECORD.$BASE_DOMAIN"
target="$DESKTOP_RECORD.$BASE_DOMAIN"
if [[ $action == check ]]; then
    exec bash check.sh "$host" "$ip" "$target" "$name"
fi

zone=$(cloudflare "?name=$BASE_DOMAIN" | jq -er '.[0].id')
records=$(cloudflare "/$zone/dns_records?name=$name")
if ! jq -e --arg target "$target" \
    'length == 0 or any(.[]; .type == "CNAME" and .content == $target and .proxied == false)' <<<"$records" >/dev/null; then
    echo "Expected a DNS-only CNAME: $name -> $target" >&2
    exit 1
fi
echo "Preflight OK"
[[ $action != preflight ]] || exit 0

dir=$(ssh -4 "$host" mktemp -d)
trap 'ssh -4 "$host" "rm -rf -- $dir"' EXIT
scp -4q init.sh sunshine.sh packages.txt Caddyfile caddy.service "$host:$dir/"
printf '%s\n' "BASE_DOMAIN=$BASE_DOMAIN" "CLOUDFLARE_DDNS_KEY=$CLOUDFLARE_DDNS_KEY" \
    "DESKTOP_RECORD=$DESKTOP_RECORD" "SUNSHINE_HOST=$name" |
    ssh -4 "$host" "cat > $dir/caddy.env"
ssh -4t "$host" "cd $dir && su -s /bin/bash root init.sh $action $iface $lan && bash sunshine.sh"

if [[ $records == '[]' ]]; then
    cloudflare "/$zone/dns_records" --json \
        "{\"type\":\"CNAME\",\"name\":\"$name\",\"content\":\"$target\",\"proxied\":false}" >/dev/null
fi
