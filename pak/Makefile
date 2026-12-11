# Battery Care pak top-level orchestrator.
# Cross-compiles batterycare.elf for each platform inside Docker using NextUI's
# workspace, then assembles build/Battery Care.pak/ carrying every platform.

PLATFORMS   := tg5040 h700
# Only picks the Tools/<platform>/ folder for `make push`.
PLATFORM    ?= tg5040
# Pinned by digest (= :latest as of 2026-10-30, tg5040-toolchain d1a347d2).
# Builds h700 too: NextUI's h700 toolchain is this compiler and TrimUI SDK
# sysroot plus a patched SDL2, which the device's NextUI supplies at runtime.
TOOLCHAIN_IMG := ghcr.io/loveretro/tg5040-toolchain@sha256:f131c6af64029a8723d0ce8d3c2682642f5f091b04714f6beedda9bec18477ab

# The NextUI release the pak links against. libmsettings and the common UI
# sources must match the NextUI on the device (.system/version.txt), so bump
# this with NextUI. 39a06dea = NextUI-20261013-0.
NEXTUI_REF  := 39a06deadfdd2bd08209208ff40752c8e51a449d
NEXTUI_DIR  := ext/NextUI
PAK_WS      := $(NEXTUI_DIR)/workspace/batterycare
PAK_NAME    := Battery Care.pak
PAK_DIR     := build/$(PAK_NAME)
# GitHub rewrites spaces in release asset names to dots; match that so the
# uploaded artifact name equals pak.json's release_filename (Pak Store check).
RELEASE_ZIP := Battery.Care.pak.zip

.PHONY: all ext patch-readonly $(PLATFORMS) pak pakz push clean help

all: pak

# Fetch NextUI at NEXTUI_REF (gitignored, shallow); refetch when the pin moves.
ext:
	@if [ "$$(git -C $(NEXTUI_DIR) rev-parse HEAD 2>/dev/null)" != "$(NEXTUI_REF)" ]; then \
		echo "fetching NextUI $(NEXTUI_REF) into $(NEXTUI_DIR)..."; \
		rm -rf $(NEXTUI_DIR) && git init -q $(NEXTUI_DIR) && \
		git -C $(NEXTUI_DIR) fetch -q --depth 1 https://github.com/LoveRetro/NextUI.git $(NEXTUI_REF) && \
		git -C $(NEXTUI_DIR) -c advice.detachedHead=false checkout -q FETCH_HEAD; \
	fi
	@mkdir -p $(PAK_WS)/src $(PAK_WS)/res
	@cp -an src/. $(PAK_WS)/src/ 2>/dev/null || true
	@cp -an res/. $(PAK_WS)/res/ 2>/dev/null || true

# NextUI's CFG layer rewrites minuisettings.txt from CFG_quit and from every
# CFG_set* (even the ones CFG_init itself triggers while parsing).  This pak
# only CONSUMES the theme; a pak writing the file back with a vendored vintage
# that mismatches the installed NextUI corrupts the theme (e.g. the pre-alpha
# "0x%06X" writer turned black 0x000000FF into blue).  Neuter CFG_sync in the
# clone; idempotent, and the build fails loudly if the upstream shape drifts.
patch-readonly: ext
	@if ! grep -q 'read-only consumer' $(NEXTUI_DIR)/workspace/all/common/config.c; then \
		sed -i 's|^void CFG_sync(void)|void CFG_sync(void)\n{\n    /* read-only consumer: this pak never rewrites minuisettings.txt */\n}\n\nstatic void CFG_sync_disabled(void) __attribute__((unused));\nstatic void CFG_sync_disabled(void)|' \
			$(NEXTUI_DIR)/workspace/all/common/config.c; \
	fi
	@grep -q 'read-only consumer' $(NEXTUI_DIR)/workspace/all/common/config.c || \
		{ echo 'ERROR: CFG_sync read-only patch did not apply'; exit 1; }

# Stage our src/ and res/ into the workspace, then build the platform's
# libmsettings + the elf. Runs as root (libmsettings installs its header into
# the image's PREFIX_LOCAL) and hands the workspace back to the host user on exit.
$(PLATFORMS): ext patch-readonly
	cp -a src/. $(PAK_WS)/src/
	cp -a res/. $(PAK_WS)/res/
	docker run --rm \
		-v "$(CURDIR)/$(NEXTUI_DIR)":/workspace \
		-w /workspace $(TOOLCHAIN_IMG) \
		/bin/bash -c "set -e; trap 'chown -R $$(id -u):$$(id -g) /workspace' EXIT; \
			cd workspace/$@/libmsettings && make >/dev/null && \
			mkdir -p /workspace/workspace/batterycare/lib/$@ && \
			cp libmsettings.so /workspace/workspace/batterycare/lib/$@/ && \
			cd ../../batterycare/src && make PLATFORM=$@"

# Assemble installable .pak/ directory (launch.sh picks bin/ and lib/ by $PLATFORM).
pak: $(PLATFORMS)
	rm -rf "$(PAK_DIR)"
	mkdir -p "$(PAK_DIR)/res" "$(PAK_DIR)/daemon" "$(PAK_DIR)/hooks"
	for p in $(PLATFORMS); do \
		mkdir -p "$(PAK_DIR)/bin/$$p" "$(PAK_DIR)/lib/$$p" && \
		cp $(PAK_WS)/bin/$$p/batterycare.elf "$(PAK_DIR)/bin/$$p/" && \
		cp $(PAK_WS)/lib/$$p/libmsettings.so "$(PAK_DIR)/lib/$$p/" && \
		chmod +x "$(PAK_DIR)/bin/$$p/batterycare.elf" || exit 1; \
	done
	cp -a $(PAK_WS)/res/.                        "$(PAK_DIR)/res/"
	cp launch.sh                                 "$(PAK_DIR)/launch.sh"
	cp ../pak.json                               "$(PAK_DIR)/pak.json"
	cp hook-handler.sh                           "$(PAK_DIR)/hook-handler.sh"
	cp pmic.sh                                   "$(PAK_DIR)/pmic.sh"
	cp installer.sh                              "$(PAK_DIR)/installer.sh"
	cp daemon/battery-care-daemon.sh             "$(PAK_DIR)/daemon/"
	cp hooks/boot.sh                             "$(PAK_DIR)/hooks/"
	chmod +x "$(PAK_DIR)/launch.sh" \
	         "$(PAK_DIR)/hook-handler.sh" \
	         "$(PAK_DIR)/installer.sh" \
	         "$(PAK_DIR)/daemon/battery-care-daemon.sh" \
	         "$(PAK_DIR)/hooks/boot.sh"
	@echo "built $(PAK_DIR)/ — copy to SD_ROOT/Tools/<platform>/"

pakz: pak
	cd build && rm -f "$(RELEASE_ZIP)" && \
		python3 -c "import zipfile,os; \
z=zipfile.ZipFile('$(RELEASE_ZIP)','w',zipfile.ZIP_DEFLATED); \
[z.write(os.path.join(r,f), os.path.relpath(os.path.join(r,f),'.')) for r,_,fs in os.walk('$(PAK_NAME)') for f in fs]; \
z.close()"
	@echo "built build/$(RELEASE_ZIP)"

# Push the assembled pak to the device via adb (device must be in adb mode).
# With several devices attached: make push ADB="adb -s SERIAL". For an H700
# device add PLATFORM=h700.
ADB ?= adb
push: pak
	$(ADB) shell "mkdir -p '/mnt/SDCARD/Tools/$(PLATFORM)/$(PAK_NAME)'"
	$(ADB) push "$(PAK_DIR)/." "/mnt/SDCARD/Tools/$(PLATFORM)/$(PAK_NAME)/"
	@echo "pushed to /mnt/SDCARD/Tools/$(PLATFORM)/$(PAK_NAME)/"

clean:
	rm -rf build
	-rm -rf $(PAK_WS)/bin $(PAK_WS)/lib $(PAK_WS)/libmsettings.so

help:
	@echo "Targets:"
	@echo "  make ext       Clone NextUI source if missing"
	@echo "  make tg5040    Build batterycare.elf + libmsettings.so inside Docker"
	@echo "  make h700      Same, for Anbernic H700"
	@echo "  make pak       Build + assemble build/$(PAK_NAME)/"
	@echo "  make pakz      Build + zip"
	@echo "  make push      Build + push to device via adb (PLATFORM=h700 for H700)"
	@echo "  make clean     Remove build artifacts"
