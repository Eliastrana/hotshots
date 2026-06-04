#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ENV_FILE="${ENV_FILE:-$SCRIPT_DIR/printer.env}"
PYTHON_BIN="${PYTHON_BIN:-python3}"
PYTHON_SCRIPT="${PYTHON_SCRIPT:-$SCRIPT_DIR/print_latest_photo.py}"

if [[ -f "$ENV_FILE" ]]; then
  # shellcheck disable=SC1090
  set -a
  source "$ENV_FILE"
  set +a
fi

PRINTER_PORT="${PRINTER_PORT:-/dev/rfcomm0}"
RFCOMM_BIND="${RFCOMM_BIND:-1}"
RFCOMM_DEVICE="${RFCOMM_DEVICE:-hci0}"
RFCOMM_CHANNEL="${RFCOMM_CHANNEL:-1}"
PRINTER_CONNECT_MODE="${PRINTER_CONNECT_MODE:-rfcomm}"

connect_printer() {
  if [[ "$PRINTER_CONNECT_MODE" == "none" ]]; then
    return
  fi

  if [[ "$PRINTER_CONNECT_MODE" == "custom" ]]; then
    if [[ -z "${PRINTER_CONNECT_CMD:-}" ]]; then
      echo "PRINTER_CONNECT_MODE=custom requires PRINTER_CONNECT_CMD" >&2
      exit 1
    fi

    eval "$PRINTER_CONNECT_CMD"
    return
  fi

  if [[ -z "${PRINTER_MAC:-}" ]]; then
    echo "Set PRINTER_MAC in $ENV_FILE or export it before running this script." >&2
    exit 1
  fi

  sudo rfcomm release "$RFCOMM_BIND" >/dev/null 2>&1 || true
  sudo rfcomm bind "$RFCOMM_BIND" "$RFCOMM_DEVICE" "$PRINTER_MAC" "$RFCOMM_CHANNEL"
}

cleanup() {
  if [[ "$PRINTER_CONNECT_MODE" == "rfcomm" ]]; then
    sudo rfcomm release "$RFCOMM_BIND" >/dev/null 2>&1 || true
  fi
}

trap cleanup EXIT INT TERM

connect_printer
exec "$PYTHON_BIN" "$PYTHON_SCRIPT"
