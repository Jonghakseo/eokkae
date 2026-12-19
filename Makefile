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

.PHONY: build test app dmg release run install

build:
	swift build

test:
	swift test $(TEST_FLAGS)

app:
	scripts/bundle.sh

# A DMG to hand to others: signed ad hoc unless CODESIGN_IDENTITY names a Developer ID (see scripts/release.sh).
dmg:
	RELEASE=1 scripts/bundle.sh
	scripts/dmg.sh

release:
	scripts/release.sh

run: app
	open $(APP)

install: app
	-pkill -x $(APP_NAME)
	sleep 1
	mkdir -p $(INSTALL_DIR)
	rm -rf $(INSTALL_APP)
	cp -R $(APP) $(INSTALL_DIR)/
	open $(INSTALL_APP)
