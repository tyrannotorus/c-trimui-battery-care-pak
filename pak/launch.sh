#!/bin/sh
DIR="$(dirname "$0")"
cd "$DIR" || exit 1

[ -z "$PLATFORM" ] && PLATFORM="tg5040"

export PAK_DIR="$DIR"
export LD_LIBRARY_PATH="$DIR/lib/$PLATFORM:$DIR/lib:$LD_LIBRARY_PATH"

# Install the boot hook on first launch, and refresh it after a pak update.
if [ -n "$USERDATA_PATH" ] && ! cmp -s "$DIR/hooks/boot.sh" "$USERDATA_PATH/.hooks/boot.d/battery-care.sh"; then
    "$DIR/installer.sh" enable
fi

# Reconcile daemon with current settings.cfg before showing the menu.
"$DIR/hook-handler.sh" ensure

"$DIR/bin/$PLATFORM/batterycare.elf" > "$DIR/battery-care.log" 2>&1
