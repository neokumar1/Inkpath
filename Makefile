.PHONY: app try test looks icon release install clean

app: ## Build build/Inkpath.app
	@scripts/bundle.sh

try: ## Open a separate copy with made-up days
	@TRY=1 scripts/bundle.sh
	@scripts/swift.sh run -c release InkpathRender days build/days
	@open -n --env INKPATH_DAYS="$(CURDIR)/build/days" "build/Inkpath Try.app"

test: ## Build and run every test
	@scripts/test.sh

looks: ## Draw quiet, normal and busy days in every style to build/looks
	@scripts/swift.sh run -c release InkpathRender looks build/looks

icon: ## Make the app icon again after changing it
	@scripts/icon.sh

release: ## Make build/release/Inkpath.dmg
	@scripts/release.sh

install: app ## Copy Inkpath to the Applications folder and open it
	@scripts/install.sh

clean:
	@rm -rf .build build
