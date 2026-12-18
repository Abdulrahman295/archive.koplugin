# Internet Archive for KOReader: developer tasks.
# Run `make help` for the list.

PLUGIN  := archive.koplugin
VERSION := $(shell sed -n 's/.*version = "\(.*\)".*/\1/p' $(PLUGIN)/_meta.lua)
DIST    := dist/$(PLUGIN)-$(VERSION).zip

.DEFAULT_GOAL := help
.PHONY: help check lint test e2e smoke-live ui emulator screenshots dist clean

help: ## Show this help
	@grep -E '^[a-z0-9-]+:.*## ' $(MAKEFILE_LIST) | awk 'BEGIN {FS = ":.*## "} {printf "  %-12s %s\n", $$1, $$2}'

check: lint test ## Syntax check and unit tests (no network)

lint: ## Syntax-check every Lua file
	@scripts/check_syntax.sh

test: ## Run the unit specs in spec/
	@scripts/test.sh

e2e: smoke-live ui emulator ## Every end-to-end check (KOReader Flatpak + network)

smoke-live: ## Real HTTP transport and Catalog against archive.org
	@scripts/e2e/smoke_live.sh

ui: ## Drive the UI headlessly; screenshots in build/shots/
	@scripts/e2e/ui_smoke.sh

emulator: ## Boot the full KOReader with the plugin installed
	@scripts/e2e/emulator_check.sh

screenshots: ## Regenerate the README screenshots in docs/screenshots/
	@SHOTS_DIR="$(CURDIR)/build/readme-shots" scripts/e2e/ui_smoke.sh "$(CURDIR)/scripts/e2e/readme_screenshots.lua"
	@scripts/e2e/emulator_check.sh
	@mkdir -p docs/screenshots
	@for shot in build/readme-shots/*.png; do name=$$(basename $$shot); cp "$$shot" "docs/screenshots/$${name#??-}"; done
	@cp build/emulator/plugin-menu.png build/emulator/settings-menu.png docs/screenshots/
	@echo "Screenshots updated in docs/screenshots/"

dist: $(DIST) ## Build the release zip (unzip into koreader/plugins/)

$(DIST): $(shell find $(PLUGIN) -type f)
	@mkdir -p dist
	@rm -f $@
	@zip -qr $@ $(PLUGIN) -x '*/.*'
	@echo "Built $@"

clean: ## Remove build/ and dist/
	@rm -rf build dist
