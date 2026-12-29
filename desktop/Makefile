HOST ?= $(notdir $(CURDIR)).local
SSH_PATH = $(if $(INFRA_SSH_USER),$(INFRA_SSH_USER)@)$(HOST)

.PHONY: init update check preflight

# update also refreshes the custom Caddy binary.
init update preflight: init.sh sunshine.sh Caddyfile caddy.service
check: check.sh
init update preflight check: packages.txt kde.sh
	@bash deploy.sh $@ "$(SSH_PATH)"
