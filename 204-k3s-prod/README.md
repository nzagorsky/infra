```shell
source bwunlock
source <(bw get notes homelab)

make secrets
make up
```

Homepage is available at `https://dash.home.<BASE_DOMAIN>` through the existing
wildcard DNS and certificate. Set the Minecraft status endpoint by running
`make cluster-vars` with the homelab environment loaded. It uses
`MINECRAFT_HOST:25565` by default; set `MINECRAFT_STATUS_ADDRESS` to a
game hostname and port to follow DNS instead.
