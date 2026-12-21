#!/usr/bin/env bash
# Custom MOTD template: solid flat retro clock icon + clean colorful system stats
# Customize OWNER_TITLE via environment variable or edit the default below.

export LC_ALL=C
OWNER_TITLE="${OWNER_TITLE:-Y O U R   N A M E}"

if [ "${TERM:-}" = "linux" ]; then
  ORANGE_BG='\e[43m'
  CREAM_BG='\e[47m'
  ORANGE='\e[1;33m'
  AMBER='\e[33m'
  CREAM='\e[1;37m'
  DARK_ON_CREAM='\e[30;47m'
  DIM='\e[37m'
  CYAN='\e[36m'
  GREEN='\e[1;32m'
  YELLOW='\e[1;33m'
  RED='\e[1;31m'
  BLUE='\e[1;34m'
  RST='\e[0m'
  HR='------------------------------------------------------------'
  DOT='*'
  EYE='o'
  NOSE='\/'
  SMILE='\__/'
else
  ORANGE_BG='\e[48;5;208m'
  CREAM_BG='\e[48;5;230m'
  ORANGE='\e[38;5;208m'
  AMBER='\e[38;5;214m'
  CREAM='\e[1;38;5;230m'
  DARK_ON_CREAM='\e[38;5;234;48;5;230m'
  DIM='\e[38;5;245m'
  CYAN='\e[38;5;80m'
  GREEN='\e[38;5;114m'
  YELLOW='\e[38;5;221m'
  RED='\e[38;5;203m'
  BLUE='\e[38;5;75m'
  RST='\e[0m'
  HR='────────────────────────────────────────────────────────────'
  DOT='·'
  EYE='●'
  NOSE='╲╱'
  SMILE='╰──╯'
fi

KERNEL=$(uname -r | sed 's/-ophub//')
ROOT_SRC=$(findmnt -no SOURCE / 2>/dev/null || echo "")
case "$ROOT_SRC" in
  *mmcblk*) BOOT_DEV="eMMC" ;;
  *sd*)     BOOT_DEV="USB" ;;
  *)        BOOT_DEV="${ROOT_SRC:-unknown}" ;;
esac

CPUS=$(nproc 2>/dev/null || echo "?")
FREQ_KHZ=$(cat /sys/devices/system/cpu/cpu0/cpufreq/scaling_cur_freq 2>/dev/null || echo "")
if [ -n "$FREQ_KHZ" ]; then
  FREQ=$(awk -v f="$FREQ_KHZ" 'BEGIN{printf "%.2f GHz", f/1000000}')
  CPU_STR="${CPUS}x A53 @ ${FREQ}"
else
  CPU_STR="${CPUS}x A53"
fi

TEMP_RAW=$(cat /sys/class/thermal/thermal_zone0/temp 2>/dev/null || echo "")
if [ -n "$TEMP_RAW" ]; then
  TEMP_C=$(awk -v t="$TEMP_RAW" 'BEGIN{printf "%.1f", t/1000}')
  TEMP_INT=${TEMP_RAW%.*}
  if [ "$TEMP_INT" -ge 75000 ]; then TEMP_COL="$RED"
  elif [ "$TEMP_INT" -ge 60000 ]; then TEMP_COL="$YELLOW"
  else TEMP_COL="$GREEN"; fi
  TEMP_STR="${TEMP_C} C"
else
  TEMP_COL="$DIM"
  TEMP_STR="N/A"
fi

LOAD=$(awk '{printf "%s  %s  %s", $1, $2, $3}' /proc/loadavg 2>/dev/null || echo "N/A")
LOAD1=$(awk '{print int($1)}' /proc/loadavg 2>/dev/null || echo 0)
if [ "$LOAD1" -ge 4 ]; then LOAD_COL="$RED"
elif [ "$LOAD1" -ge 2 ]; then LOAD_COL="$YELLOW"
else LOAD_COL="$GREEN"; fi

UP_SEC=$(awk '{print int($1)}' /proc/uptime 2>/dev/null || echo 0)
UP_D=$((UP_SEC / 86400))
UP_H=$(((UP_SEC % 86400) / 3600))
UP_M=$(((UP_SEC % 3600) / 60))
UPTIME=$(printf "%dd %02dh %02dm" "$UP_D" "$UP_H" "$UP_M")

read -r MEM_USED MEM_TOT MEM_PCT < <(free -m | awk '/^Mem:/ {u=$3; t=$2; printf "%d %d %d", u, t, (t>0?int(u*100/t):0)}')
if [ "${MEM_PCT:-0}" -ge 85 ]; then MEM_COL="$RED"
elif [ "${MEM_PCT:-0}" -ge 65 ]; then MEM_COL="$YELLOW"
else MEM_COL="$GREEN"; fi
MEM_STR=$(awk -v u="$MEM_USED" -v t="$MEM_TOT" -v p="$MEM_PCT" 'BEGIN{printf "%dM / %.1fG (%d%%)", u, t/1024, p}')

read -r DSK_USED DSK_TOT DSK_PCT < <(df -h / | awk 'NR==2 {gsub("%","",$5); print $3, $2, $5}')
if [ "${DSK_PCT:-0}" -ge 85 ]; then DSK_COL="$RED"
elif [ "${DSK_PCT:-0}" -ge 70 ]; then DSK_COL="$YELLOW"
else DSK_COL="$GREEN"; fi
DSK_STR="${DSK_USED} / ${DSK_TOT} (${DSK_PCT}%)"

WIFI_IP=$(ip -4 -o addr show wlan0 2>/dev/null | awk '{split($4,a,"/"); print a[1]; exit}')
if [ -n "$WIFI_IP" ]; then
  WIFI_LINK=$(iw dev wlan0 link 2>/dev/null)
  WIFI_SSID=$(printf "%s\n" "$WIFI_LINK" | awk -F': ' '/SSID:/{print $2; exit}')
  WIFI_SIG=$(printf "%s\n" "$WIFI_LINK" | awk '/signal:/{print $2 " dBm"; exit}')
  WIFI_FREQ=$(printf "%s\n" "$WIFI_LINK" | awk '/freq:/{f=int($2); if(f>=4900) print "5G"; else print "2.4G"; exit}')
  WIFI_STR="${WIFI_SSID:-connected} ${DOT} ${WIFI_IP}"
  WIFI_COL="$GREEN"
  SIG_STR="${WIFI_SIG:-?} (${WIFI_FREQ:-?})"
  SIG_COL="$GREEN"
else
  WIFI_STR="DOWN"
  WIFI_COL="$RED"
  SIG_STR="--"
  SIG_COL="$DIM"
fi

ETH_IP=$(ip -4 -o addr show eth0 2>/dev/null | awk '{split($4,a,"/"); print a[1]; exit}')
if [ -n "$ETH_IP" ]; then
  ETH_SPD=$(cat /sys/class/net/eth0/speed 2>/dev/null || echo "")
  if [ -n "$ETH_SPD" ] && [ "$ETH_SPD" -gt 0 ] 2>/dev/null; then
    ETH_STR="${ETH_IP} (${ETH_SPD}M)"
  else
    ETH_STR="${ETH_IP}"
  fi
  ETH_COL="$GREEN"
else
  ETH_STR="DOWN"
  ETH_COL="$DIM"
fi

if [ -d /sys/class/bluetooth/hci0 ]; then
  BT_MAC=$(hciconfig hci0 2>/dev/null | awk '/BD Address:/{print $3; exit}')
  BT_STR="UP ${DOT} ${BT_MAC:-ok}"
  BT_COL="$BLUE"
else
  BT_STR="DOWN"
  BT_COL="$DIM"
fi

O="${ORANGE_BG}"
C="${CREAM_BG}"
D="${DARK_ON_CREAM}"
R="${RST}"

echo ""
if [ "${TERM:-}" = "linux" ]; then
  printf "       ${O}        ${R}\n"
  printf "     ${O}            ${R}        ${CREAM}%s${R}\n" "$OWNER_TITLE"
  printf "    ${O}   ${C}        ${O}   ${R}       ${ORANGE}----------------------------${R}\n"
  printf "    ${O}  ${D}  o    o  ${O}  ${R}       ${DIM}S905L3A  *  Armbian 27.02 Noble${R}\n"
  printf "    ${O}  ${D}    \\/    ${O}  ${R}       ${CYAN}Kernel ${KERNEL}  *  ${BOOT_DEV}${R}\n"
  printf "    ${O}   ${D}  \\__/   ${O}   ${R}\n"
  printf "     ${O}            ${R}\n"
  printf "       ${O}        ${R}\n"
  printf "        ${O}  ${R}  ${O}  ${R}\n"
else
  printf "       ${O}        ${R}\n"
  printf "     ${O}            ${R}        ${CREAM}%s${R}\n" "$OWNER_TITLE"
  printf "    ${O}   ${C}        ${O}   ${R}       ${ORANGE}─────────────────────────────${R}\n"
  printf "    ${O}  ${D}  ${EYE}    ${EYE}  ${O}  ${R}       ${DIM}S905L3A  ${DOT}  Armbian 27.02 Noble${R}\n"
  printf "    ${O}  ${D}    ${NOSE}    ${O}  ${R}       ${CYAN}Kernel ${KERNEL}  ${DOT}  ${BOOT_DEV}${R}\n"
  printf "    ${O}   ${D}  ${SMILE}  ${O}   ${R}\n"
  printf "     ${O}            ${R}\n"
  printf "       ${O}        ${R}\n"
  printf "        ${O}  ${R}  ${O}  ${R}\n"
fi
echo ""
printf "  ${ORANGE}%s${R}\n" "$HR"
printf "  ${AMBER}%-7s${R} ${CYAN}%-27s${R} ${AMBER}%-7s${R} ${TEMP_COL}%s${R}\n" \
  "CPU" "$CPU_STR" "TEMP" "$TEMP_STR"
printf "  ${AMBER}%-7s${R} ${LOAD_COL}%-27s${R} ${AMBER}%-7s${R} ${CREAM}%s${R}\n" \
  "LOAD" "$LOAD" "UPTIME" "$UPTIME"
printf "  ${AMBER}%-7s${R} ${MEM_COL}%-27s${R} ${AMBER}%-7s${R} ${DSK_COL}%s${R}\n" \
  "MEM" "$MEM_STR" "DISK" "$DSK_STR"
WIFI_PAD=27
[ "${TERM:-}" != "linux" ] && [ -n "$WIFI_IP" ] && WIFI_PAD=28
printf "  ${AMBER}%-7s${R} ${WIFI_COL}%-${WIFI_PAD}s${R} ${AMBER}%-7s${R} ${SIG_COL}%s${R}\n" \
  "WIFI" "$WIFI_STR" "SIGNAL" "$SIG_STR"
printf "  ${AMBER}%-7s${R} ${ETH_COL}%-27s${R} ${AMBER}%-7s${R} ${BT_COL}%s${R}\n" \
  "ETH" "$ETH_STR" "BT 5.0" "$BT_STR"
printf "  ${ORANGE}%s${R}\n" "$HR"
echo ""
