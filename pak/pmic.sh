# AXP2202 charger control, sourced by the daemon and hook-handler.sh.
#
# Reg 0x19 bit 1 enables the charger. It is reached through axp_reg, which works
# on the Brick and on H700 (whose regmap debugfs file is read-only): writing
# "0xRR" selects a register, reading then prints "REG[0xRR]=0xVV", and writing
# "0xRRVV" sets one.

AXP_REG=/sys/class/axp/axp_reg
CHARGER_BIT=2

# Print reg 0x19 in decimal. The selection is shared with every axp_reg user
# (the app polls it each second), so a reply for another register is retried.
reg19_read() {
    for _try in 1 2 3; do
        echo 0x19 > "$AXP_REG" 2>/dev/null || return 1
        _val=$(sed -n 's/^REG\[0x19\]=0x\([0-9a-fA-F]*\)$/\1/p' "$AXP_REG" 2>/dev/null)
        [ -n "$_val" ] && { echo $((0x$_val)); return 0; }
    done
    return 1
}

# Write reg 0x19; fails when the PMIC driver rejects the write.
reg19_write() {
    printf '0x19%02x\n' "$1" > "$AXP_REG" 2>/dev/null
}

# Set the charger bit if it is clear, keeping the other bits. Prints the change
# ("0x04 -> 0x06") when it made one; fails if the register can't be read or written.
charger_restore() {
    _cur=$(reg19_read) || return 1
    [ $((_cur & CHARGER_BIT)) -ne 0 ] && return 0
    reg19_write $((_cur | CHARGER_BIT)) || return 1
    printf '0x%02x -> 0x%02x\n' "$_cur" $((_cur | CHARGER_BIT))
}
