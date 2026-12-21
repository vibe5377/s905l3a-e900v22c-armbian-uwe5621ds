#!/usr/bin/env bash
set -euo pipefail

if [[ $# -ne 2 ]]; then
  echo "Usage: $0 <input-e900v22c.dtb> <output.dtb>" >&2
  exit 1
fi

SRC="$1"
DST="$2"

tmp=$(mktemp)
trap 'rm -f "$tmp"' EXIT
cp "$SRC" "$tmp"

pwm=$(fdtget "$tmp" /__symbols__ pwm_ef)
pin=$(fdtget "$tmp" /__symbols__ pwm_e_pins)
xtal=$(fdtget "$tmp" /__symbols__ xtal)
mmc=$(fdtget "$tmp" /__symbols__ sd_emmc_a)

# 1. Enable PWM_E for wifi32k clock
fdtput -t i "$tmp" "$pwm" clocks "$(fdtget "$tmp" "$xtal" phandle)"
fdtput -t s "$tmp" "$pwm" clock-names clkin0
fdtput -t s "$tmp" "$pwm" pinctrl-names default
fdtput -t i "$tmp" "$pwm" pinctrl-0 "$(fdtget "$tmp" "$pin" phandle)"
fdtput -t s "$tmp" "$pwm" status okay

# 2. Enable in-band SDIO IRQ and lower clock to 50 MHz (keep amlogic,dram-access-quirk intact)
fdtput "$tmp" "$mmc" cap-sdio-irq
fdtput -t u "$tmp" "$mmc" max-frequency 50000000

# 3. Add SDIO Wi-Fi child node
wifi="${mmc}/wifi@1"
fdtput -c "$tmp" "$wifi"
fdtput -t i "$tmp" "$wifi" reg 1
fdtput -t s "$tmp" "$wifi" compatible sprd,unisoc-wifi

# 4. Add /uwe-bsp node for Unisoc WCN BSP driver
fdtput -c "$tmp" /uwe-bsp
fdtput -t s "$tmp" /uwe-bsp compatible unisoc,uwe_bsp
fdtput "$tmp" /uwe-bsp data-irq

# Validate round-trip compilation
dtc -q -I dtb -O dts "$tmp" >/dev/null
cp "$tmp" "$DST"
echo "Patched DTB written to $DST"
