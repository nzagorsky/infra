#!/usr/bin/env bash
set -euo pipefail

# Keep existing Sunshine settings; only Caddy should reach the admin UI.
conf="$HOME/.config/sunshine/sunshine.conf"
mkdir -p "$(dirname "$conf")"
[[ -f $conf ]] || touch "$conf"
domain=$(sed -n 's/^BASE_DOMAIN=//p' caddy.env)
sed -E '/^(origin_web_ui_allowed|csrf_allowed_origins) *=/d' "$conf" > sunshine.conf
echo 'origin_web_ui_allowed = pc' >> sunshine.conf
echo "csrf_allowed_origins = https://sunshine.lab.$domain" >> sunshine.conf
if ! cmp -s sunshine.conf "$conf"; then
    install -m 600 sunshine.conf "$conf"
    systemctl --user try-restart app-dev.lizardbyte.app.Sunshine.service
fi
systemctl --user enable --now app-dev.lizardbyte.app.Sunshine.service
