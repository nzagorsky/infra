-include .env
export DESKTOP_RECORD SUNSHINE_RECORD
ifndef HOST
$(error Set HOST in .env; see .env.example)
endif

SSH_PATH = $(if $(INFRA_SSH_USER),$(INFRA_SSH_USER)@)$(HOST)

.PHONY: init update check preflight

# update also refreshes the custom Caddy binary.
init update preflight: init.sh sunshine.sh Caddyfile caddy.service
check: check.sh
init update preflight check: packages.txt
	@bash deploy.sh $@ "$(SSH_PATH)"
