# S905L3A (E900V22C) Armbian — UNISOC UWE5621DS Wi-Fi, Bluetooth 5.0, 4-Core & eMMC

Minimal, reproducible kernel patches, device-tree updates, firmware setup, and eMMC boot notes to get full hardware support on **Skyworth E900V22C** (Amlogic **S905L3A** / G12A) TV boxes running **Armbian 27.02 Noble (`6.12.122-ophub`)** directly from onboard eMMC.

## Live Boot Demo (Standalone eMMC)

<p align="center">
  <img src="assets/boot-demo.jpg" alt="Standalone eMMC boot on S905L3A E900V22C" width="520" />
</p>

<p align="center">
  <sub>Standalone boot from onboard eMMC (no USB drive): 4-core Cortex-A53 @ 1.91 GHz, 28.0 °C, 251M / 1.9G RAM (12%), 949M / 6.4G eMMC (15%), Wi-Fi &amp; Bluetooth 5.0 online, minimal HDMI console prompt.</sub>
</p>

## Verified Features

- **Wi-Fi (UNISOC UWE5621DS, dual-band 2.4 GHz / 5 GHz)**: Auto-initializes at cold boot, scans both 2.4 GHz and 5 GHz APs, connects automatically (including hidden SSIDs).
- **Bluetooth 5.0 (`hci0` via `sprdbt_tty.ko` + BlueZ)**: Auto-attaches over `/dev/ttyBT0` via systemd (`btattach -B /dev/ttyBT0 -P h4`) and scans BLE/classic devices cleanly.
- **Full 4-Core SMP + Dynamic cpufreq (`1.00–1.91 GHz`)**: Fixes the `bypass_clk_disable` CPU PLL corruption bug that previously caused random boot `Segmentation fault` crashes on G12A (requiring `maxcpus=1 cpufreq.off=1` as a workaround).
- **Headless + HDMI Console**: Preserves `tty1` console output over HDMI (`1920x1080@60`) with a lightweight ~950 MB rootfs on onboard eMMC (~5.4 GB free on a 7.1 GB eMMC) and ~270 MB RAM usage at idle.
- **Standalone eMMC Boot**: Boots directly without a USB drive.

## Hardware

| Component | Details |
| :--- | :--- |
| SoC | Amlogic S905L3A (G12A, 4x Cortex-A53) |
| Board | Skyworth E900V22C (100 Mbps internal Ethernet PHY) |
| Wireless | UNISOC UWE5621DS (Marlin3E chip ID `0x56630001`, 3-antenna calibration) |
| Storage | ~7.1 GiB onboard eMMC (`mmcblk2`) |
| Base Image | `ophub/amlogic-s9xxx-armbian` Noble Server (`6.12.122-ophub`) |
| Kernel Base Commit | `ophub/linux-6.12.y` @ `56ed87a9978da76d7cdbadf9302c2219f99daf8e` |

## Root Causes & Fixes

Every single issue below was traced directly to source code and verified on real hardware:

1. **DTB missing PWM clock, SDIO Wi-Fi node, `cap-sdio-irq`, and `/uwe-bsp`** (`dts/`)
   - Enabling `pwm_ef` fixes deferred probing of `wifi32k`, `sdio-pwrseq`, and `ffe03000.mmc`.
   - Adding `wifi@1` (`sprd,unisoc-wifi`) enables SDIO matching; adding `/uwe-bsp` (`unisoc,uwe_bsp`, `data-irq`) fixes a NULL dereference in `get_loopcheck_status`.
   - Adding `cap-sdio-irq;` enables hardware in-band SDIO interrupts.
   - `amlogic,dram-access-quirk;` **must remain enabled** on G12A; removing it causes SDIO card enumeration to time out.

2. **Leaked ADMA mode breaks CMD53 reads on G12A** (`patches/0001-...patch`)
   - In `drivers/net/wireless/uwe5622/unisocwcn/Makefile`, the Allwinner `CONFIG_AW_WIFI_DEVICE_UWE5622` block unconditionally defines `CONFIG_SDIO_TX_ADMA_MODE` and `CONFIG_SDIO_RX_ADMA_MODE`.
   - With `amlogic,dram-access-quirk`, `meson-gx-mmc` restricts transfers to `max_segs = 1` and `max_blk_count = 3` (1536 bytes SRAM bounce buffer). ADMA builds 2+ SG segments totaling 2048 bytes, causing `CMD53 read failed with code -22`.
   - Also adds `skyworth,e900v22c` to `wcn_boot.c` so `marlin_request_firmware()` loads `wcnmodem.bin` cleanly via `request_firmware_direct()` without spoofing another board's DT compatible string.

3. **Non-ADMA RX read size exceeds 1536-byte SRAM limit** (`patches/0002-...patch`)
   - `sdiohal_rx_thread()` defaults to reading 2048 bytes (`4 x 512`). `sdio_readsb()` splits this into 1536 + 512 bytes, causing the driver to read `valid_len`/`rx_dtbs` from the wrong offset.
   - Clamping `read_len` to `host->max_req_size` aligned down to `SDIOHAL_BLK_SIZE` (1536 bytes on G12A) immediately restores CP2 version handshake and full Wi-Fi functionality.

4. **Bluetooth module `sprdbt_tty.ko` missing & `modpost` failure** (`patches/0003-...patch`)
   - The stock image does not ship `sprdbt_tty.ko` (`CONFIG_TTY_OVERY_SDIO` disabled).
   - `tty-sdio/bt_init.c` guards `get_custom_mac_address()` with `IS_ENABLED(CONFIG_SUNXI_ADDR_MGT)` instead of `IS_BUILTIN(...)`, causing an undefined symbol error when `sunxi-addr` is built as a module on non-Allwinner boards.

5. **4-core boot crashes / memory corruption on G12A** (`patches/0004-...patch`)
   - Upstream `ophub/linux-6.12.y` commit `a565604fd7a50de6aac72a253710d2f345e71060`: defaults `bypass_clk_disable` to `0` so `cpufreq` properly disables/resets/locks `sys_pll` during frequency changes, allowing removal of `maxcpus=1 cpufreq.off=1`.

## Repository Layout

```text
.
├── patches/
│   ├── 0001-unisocwcn-disable-leaked-adma-and-add-e900v22c.patch
│   ├── 0002-unisocwcn-clamp-sdio-rx-to-host-max-req-size.patch
│   ├── 0003-tty-sdio-fix-sunxi-addr-mgt-builtin-check.patch
│   └── 0004-clk-meson-fix-cpu-pll-corruption.patch
├── dts/
│   ├── README.md
│   └── e900v22c-uwe5621ds-snippet.dts
├── etc/modules-load.d/uwe5621.conf
├── systemd/uwe5621-bt.service
├── scripts/
│   ├── patch-dtb.sh
│   └── setup-firmware-links.sh
├── assets/
│   └── boot-demo.jpg
└── extras/
    ├── 10-custom-motd.sh
    └── 99-s905l3a-prompt.sh
```

## Build Instructions

Keep the full stock kernel `.config` — **including `CONFIG_DEBUG_INFO_BTF=y`, `CONFIG_DEBUG_INFO_BTF_MODULES=y`, and `CONFIG_DEBUG_INFO_DWARF5=y`** — so `struct module` size matches all existing `.ko` modules in `/lib/modules/6.12.122-ophub`. Install `pahole` on your build host.

```bash
# 1. Start from ophub/linux-6.12.y commit 56ed87a9978da76d7cdbadf9302c2219f99daf8e
cp /boot/config-6.12.122-ophub .config

# 2. Apply patches
git apply /path/to/repo/patches/*.patch

# 3. Enable Bluetooth TTY-over-SDIO module
scripts/config --module TTY_OVERY_SDIO --enable TTY_OVERY_SDIO_BT_VENDOR_INIT
make olddefconfig LOCALVERSION=-ophub

# 4. Build kernel Image (must keep exact release string 6.12.122-ophub)
make -j$(nproc) LOCALVERSION=-ophub Image

# 5. Build sprdbt_tty.ko (append rfkill symbols from net/rfkill/Module.symvers if needed)
make -j$(nproc) LOCALVERSION=-ophub modules_prepare
make -j$(nproc) LOCALVERSION=-ophub M=drivers/net/wireless/uwe5622/tty-sdio modules
```

## Device Setup

```bash
# 1. Patch DTB (back up your original first)
sudo ./scripts/patch-dtb.sh \
  /boot/dtb/amlogic/meson-g12a-s905l3a-e900v22c.dtb \
  /boot/dtb/amlogic/meson-g12a-s905l3a-e900v22c.dtb

# 2. Install kernel Image to /boot/zImage and /boot/vmlinuz-6.12.122-ophub
#    and sprdbt_tty.ko to /lib/modules/6.12.122-ophub/kernel/drivers/net/wireless/uwe5622/tty-sdio/
sudo depmod -a

# 3. Link UWE5621DS firmware & antenna calibration files at /lib/firmware/
sudo ./scripts/setup-firmware-links.sh

# 4. Enable autoload for Wi-Fi and Bluetooth modules
sudo install -m 644 etc/modules-load.d/uwe5621.conf /etc/modules-load.d/uwe5621.conf

# 5. Install BlueZ and enable Bluetooth HCI attach service
sudo apt-get update && sudo apt-get install -y bluez
sudo install -m 644 systemd/uwe5621-bt.service /etc/systemd/system/uwe5621-bt.service
sudo systemctl daemon-reload
sudo systemctl enable --now uwe5621-bt.service bluetooth.service
```

## eMMC Installation Pitfall (`armbian-install`)

When installing to onboard eMMC (`mmcblk2`) with `armbian-install` (board ID `304`, `ext4`):

- If your USB boot partition does **not** use `u-boot.ext` (direct `booti` from vendor U-Boot), passing `-m yes` copies `u-boot-e900v22c.bin` to `u-boot.emmc` and `u-boot.ext` on `mmcblk2p1`.
- The first line of `emmc_autoscript` jumps into `u-boot.emmc` if present, which causes a black screen / failed boot on this box.
- **Fix**: Delete `u-boot.emmc` and `u-boot.ext` from `mmcblk2p1` so `emmc_autoscript` boots `/zImage` + `/uInitrd` + `dtb` directly, and ensure `rootwait` is present in `uEnv.txt` `APPEND=`.

## Optional Extras (`extras/`)

- `10-custom-motd.sh`: Solid flat retro clock-style MOTD banner with colorful, aligned stats (`CPU`, `TEMP`, `LOAD`, `UPTIME`, `MEM`, `DISK`, `WIFI`, `SIGNAL`, `ETH`, `BT 5.0`) and automatic ASCII fallback on `TERM=linux` (HDMI `tty1`). Set `OWNER_TITLE` to your own display name.
- `99-s905l3a-prompt.sh`: Minimal bash prompt (`s905l3a ~ $`).

## Notes on Wireless Compatibility

- Both 2.4 GHz and 5 GHz scanning work reliably out of the box.
- On some Wi-Fi 6 (HE / 160 MHz) routers, 5 GHz association with the 3-antenna calibration file may fail with `status_code=1`, while 2.4 GHz connects cleanly. Verify with your AP configuration or alternate calibration files as needed.

## Credits

- [ophub/amlogic-s9xxx-armbian](https://github.com/ophub/amlogic-s9xxx-armbian)
- [ophub/linux-6.12.y](https://github.com/ophub/linux-6.12.y) (including commit `a565604f`)
