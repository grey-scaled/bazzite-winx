#!/usr/bin/env bash
#
# uninstall.sh — remove winx-powermenu from user-space.
# Keeps your config by default; pass --purge to remove it too.
#
set -euo pipefail

PURGE=0
[ "${1:-}" = "--purge" ] && PURGE=1

DATA_HOME="${XDG_DATA_HOME:-$HOME/.local/share}"
CONFIG_HOME="${XDG_CONFIG_HOME:-$HOME/.config}"
BIN_DIR="$HOME/.local/bin"
LIB_DIR="$DATA_HOME/winx-powermenu"
APP_DIR="$DATA_HOME/applications"
CFG_DIR="$CONFIG_HOME/winx-powermenu"
DESKTOP_ID="winx-powermenu.desktop"

info() { printf '  \033[32m•\033[0m %s\n' "$*"; }

echo "Uninstalling winx-powermenu …"

rm -f  "$BIN_DIR/winx-powermenu"       && info "removed script"
rm -rf "$LIB_DIR"                      && info "removed library"
rm -f  "$APP_DIR/$DESKTOP_ID"          && info "removed launcher"

# Remove the global shortcut entry.
if command -v kwriteconfig6 >/dev/null 2>&1; then
    kwriteconfig6 --file kglobalshortcutsrc --group "$DESKTOP_ID" --delete-group >/dev/null 2>&1 || true
    systemctl --user restart plasma-kglobalaccel.service >/dev/null 2>&1 || true
    info "removed global shortcut"
fi

if command -v kbuildsycoca6 >/dev/null 2>&1; then
    kbuildsycoca6 --noincremental >/dev/null 2>&1 || true
fi

if [ "$PURGE" -eq 1 ]; then
    rm -rf "$CFG_DIR" && info "removed config ($CFG_DIR)"
else
    info "kept config ($CFG_DIR) — pass --purge to remove it"
fi

echo "Done."
