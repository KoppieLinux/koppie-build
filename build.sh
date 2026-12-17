#!/usr/bin/env bash
set -euo pipefail

# Resolve real user and home directory even if invoked with sudo
REAL_USER="${SUDO_USER:-$USER}"
REAL_HOME="$(getent passwd "$REAL_USER" | cut -d: -f6)"

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BUILD_DIR="$REAL_HOME/build"
WORK_DIR="$BUILD_DIR/koppie-work"
OUT_DIR="$BUILD_DIR/iso"
LOG_DIR="$BUILD_DIR/logs"
LOG_FILE="$LOG_DIR/build-$(date +%Y%m%d-%H%M%S).log"

# Check if mkarchiso is installed
if ! command -v mkarchiso &> /dev/null; then
    echo "[ERROR] 'mkarchiso' is not installed. Install it with: sudo pacman -S archiso"
    exit 1
fi

# Escalate privileges automatically if not already root
if [[ "$EUID" -ne 0 ]]; then
    echo "==> Requesting root privileges..."
    exec sudo "$0" "$@"
fi

echo "==> Cleaning up previous work directory..."
if [[ -d "$WORK_DIR" ]]; then
    rm -rf "$WORK_DIR"
fi

echo "==> Preparing build directories..."
mkdir -p "$OUT_DIR" "$LOG_DIR"

echo "==> Starting koppielinux ISO build..."
echo "    Profile : $SCRIPT_DIR"
echo "    Output  : $OUT_DIR"
echo "    Log     : $LOG_FILE"

mkarchiso -v \
    -w "$WORK_DIR" \
    -o "$OUT_DIR" \
    "$SCRIPT_DIR" 2>&1 | tee "$LOG_FILE"

# Fix output ownership back to the regular user
chown -R "$REAL_USER":"$REAL_USER" "$OUT_DIR" "$LOG_DIR"

echo "==> Build complete! ISO saved to: $OUT_DIR"
