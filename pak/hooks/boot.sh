#!/bin/sh
# Battery Care boot hook. NextUI runs everything in $USERDATA_PATH/.hooks/boot.d/
# at startup. Self-healing: if our pak directory has been deleted, this script
# removes itself, kills any orphan daemon, and restores the charger bit.

PAK="$SDCARD_PATH/Tools/$PLATFORM/Battery Care.pak"
PIDFILE="/tmp/battery-care-daemon.pid"
AXP_REG="/sys/class/axp/axp_reg"   # "0x19" selects reg 0x19, "0x19VV" writes it

if [ ! -d "$PAK" ]; then
    # Pak was uninstalled. Clean up.
    if [ -f "$PIDFILE" ]; then
        pid=$(cat "$PIDFILE" 2>/dev/null)
        [ -n "$pid" ] && kill -TERM "$pid" 2>/dev/null
        rm -f "$PIDFILE"
    fi
    # Re-enable the charger (reg 0x19 bit 1). Inline: the pak's pmic.sh is gone.
    if echo 0x19 > "$AXP_REG" 2>/dev/null; then
        val=$(sed -n 's/^REG\[0x19\]=0x\([0-9a-fA-F]*\)$/\1/p' "$AXP_REG" 2>/dev/null)
        [ -n "$val" ] && printf '0x19%02x\n' "$(( 0x$val | 2 ))" > "$AXP_REG" 2>/dev/null
    fi
    rm -f "$0"
    exit 0
fi

exec "$PAK/hook-handler.sh" ensure
