# CachyOS gaming desktop

Run from this directory on the same LAN. Export `BASE_DOMAIN` and `CLOUDFLARE_DDNS_KEY` (Cloudflare Zone Read + DNS Edit). The desktop needs SSH and active UFW with incoming traffic denied by default.

```sh
make preflight  # Check prerequisites without making changes
make init       # Provision over SSH; enter the root password at the su prompt
make check      # Verify packages, services, DNS, Moonlight and HTTPS
make update     # Reapply setup and refresh Caddy
```

Open `https://sunshine.lab.$BASE_DOMAIN` to set credentials and pair Moonlight with `desktop.lab.$BASE_DOMAIN`.

`make init` and `make update` configure Plasma Login Manager to log the SSH user into Plasma Wayland at boot. Use the account you want Moonlight to access. KDE stops locking on idle, resume and session start. The screen can still power off, and `Meta+L` still locks it manually.
