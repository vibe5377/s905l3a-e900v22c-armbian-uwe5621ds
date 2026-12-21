#!/usr/bin/env bash
set -euo pipefail

FW_DIR="/lib/firmware"
UWE_DIR="${FW_DIR}/uwe5621ds"

for f in wcnmodem.bin wifi_56630001_3ant.ini wifi_56630001_2ant.ini; do
  if [[ ! -f "${UWE_DIR}/${f}" ]]; then
    echo "ERROR: missing ${UWE_DIR}/${f}" >&2
    exit 1
  fi
  ln -sfn "uwe5621ds/${f}" "${FW_DIR}/${f}"
  echo "Linked ${FW_DIR}/${f} -> uwe5621ds/${f}"
done

echo "Done. Verify with: ls -la ${FW_DIR}/wcnmodem.bin ${FW_DIR}/wifi_56630001_*.ini"
