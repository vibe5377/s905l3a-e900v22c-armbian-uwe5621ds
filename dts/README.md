# Device Tree Notes (`meson-g12a-s905l3a-e900v22c.dtb`)

The stock `meson-g12a-s905l3a-e900v22c.dtb` from `ophub/amlogic-s9xxx-armbian` (Linux `6.12.122-ophub`) disables `pwm_ef` and lacks the SDIO Wi-Fi child node, `cap-sdio-irq`, and `/uwe-bsp` node required by the UWE5621DS driver.

## Changes Made

1. **Enable `pwm_ef`** with `xtal` (`clkin0`) and `pwm_e_pins` so `wifi32k`, `sdio-pwrseq`, and `ffe03000.mmc` probe cleanly.
2. **Add `/soc/mmc@ffe03000/wifi@1`** with `compatible = "sprd,unisoc-wifi"` and `reg = <1>`.
3. **Add `cap-sdio-irq;`** to `/soc/mmc@ffe03000` so in-band SDIO interrupts work.
4. **Keep `amlogic,dram-access-quirk;`** on `/soc/mmc@ffe03000` — removing it causes SDIO card enumeration to time out on G12A S905L3A hardware. (The paired kernel patches `0002-unisocwcn-clamp-sdio-rx-to-host-max-req-size.patch` and `0005-unisocwcn-clamp-sdio-tx-to-host-max-req-size.patch` handle the 1536-byte SRAM bounce-buffer limit cleanly.)
5. **Lower `max-frequency` to `50000000` (50 MHz)** on `/soc/mmc@ffe03000` (keeping SDR50 timing and 1.8 V signaling) to improve SDIO stability under sustained Wi-Fi load.
6. **Add `/uwe-bsp`** with `compatible = "unisoc,uwe_bsp"` and boolean property `data-irq`.

See `e900v22c-uwe5621ds-snippet.dts` for the exact DTS additions, or apply directly to an existing DTB with `../scripts/patch-dtb.sh`.
