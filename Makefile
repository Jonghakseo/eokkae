APP_NAME = Eokkae
APP = build/$(APP_NAME).app
INSTALL_DIR = $(HOME)/Applications
INSTALL_APP = $(INSTALL_DIR)/$(APP_NAME).app
DEV_DIR = $(shell xcode-select -p)
TESTING_FRAMEWORKS = $(DEV_DIR)/Library/Developer/Frameworks
TESTING_LIBS = $(DEV_DIR)/Library/Developer/usr/lib
TESTING_PLUGINS = $(DEV_DIR)/usr/lib/swift/host/plugins/testing
ifneq ($(wildcard $(TESTING_FRAMEWORKS)),)
TEST_FLAGS = -Xswiftc -F$(TESTING_FRAMEWORKS) -Xlinker -F$(TESTING_FRAMEWORKS) \
	-Xlinker -rpath -Xlinker $(TESTING_FRAMEWORKS) -Xlinker -rpath -Xlinker $(TESTING_LIBS) \
	-Xswiftc -plugin-path -Xswiftc $(TESTING_PLUGINS)
endif

.PHONY: build test test-appstore app dmg release appstore screenshots run install

build:
	swift build

test:
	swift test $(TEST_FLAGS)

# The same tests against the App Store variant (no Sparkle, no update settings), built in its own folder so the
# two variants do not rebuild each other.
test-appstore:
	swift test $(TEST_FLAGS) -Xswiftc -DAPP_STORE --scratch-path .build/appstore-tests

app:
	scripts/bundle.sh

# A DMG of the current commit in build/, signed ad hoc unless CODESIGN_IDENTITY names a Developer ID. Settings meant
# for testing (a local feed, a forced version, extra build flags) are left out, so the DMG is what a release ships.
dmg:
	env -u SPARKLE_FEED_URL -u SPARKLE_ALLOW_LOCAL_HTTP -u VERSION -u BUILD_NUMBER -u SWIFT_BUILD_FLAGS \
		APP_STORE=0 RELEASE=1 scripts/bundle.sh
	env -u VERSION scripts/dmg.sh

# The DMG, update ZIP and appcast for the version tag at HEAD in build/release/. PUBLISH=1 also uploads them.
release:
	scripts/release.sh

# The Mac App Store package (sandboxed, no Sparkle) for the version tag at HEAD in build/appstore/. Needs the
# APP_STORE_* settings that scripts/appstore.sh lists; DRY_RUN=1 builds it unsigned, for checking only.
appstore:
	scripts/appstore.sh

# The App Store screenshots in docs/appstore/screenshots/, drawn by a test from the real app views with a drawn camera
# picture and made-up records (docs/appstore/screenshots.md). Without EOKKAE_SCREENSHOTS that test does nothing.
SCREENSHOTS_DIR = docs/appstore/screenshots
screenshots:
	rm -f $(SCREENSHOTS_DIR)/*.png
	EOKKAE_SCREENSHOTS=$(CURDIR)/$(SCREENSHOTS_DIR) swift test $(TEST_FLAGS) --filter AppStoreScreenshots

run: app
	open $(APP)

install: app
	-pkill -x $(APP_NAME)
	sleep 1
	mkdir -p $(INSTALL_DIR)
	rm -rf $(INSTALL_APP)
	cp -R $(APP) $(INSTALL_DIR)/
	open $(INSTALL_APP)
