#!/usr/bin/env bash
#
# install.sh — install winx-powermenu entirely into user-space.
#
# Nothing here needs root. Everything lands under XDG user directories so it
# survives Bazzite / rpm-ostree image updates untouched:
#
#   ~/.local/bin/winx-powermenu                        (executable)
#   ~/.local/share/winx-powermenu/winx-common.sh       (library)
#   ~/.local/share/applications/winx-powermenu.desktop (launcher)
#   ~/.config/winx-powermenu/config.conf               (your config, kept on reinstall)
#
# Usage:
#   ./install.sh                 # install + bind Meta+X
#   ./install.sh --shortcut "Meta+Shift+X"
#   ./install.sh --no-shortcut   # install, don't touch global shortcuts
#
set -euo pipefail

# --- options ---------------------------------------------------------------
SHORTCUT="Meta+X"
BIND_SHORTCUT=1
while [ $# -gt 0 ]; do
    case "$1" in
        --shortcut)    SHORTCUT="${2:?--shortcut needs a value}"; shift 2 ;;
        --no-shortcut) BIND_SHORTCUT=0; shift ;;
        -h|--help)
            sed -n '2,20p' "$0"; exit 0 ;;
        *) echo "Unknown option: $1" >&2; exit 2 ;;
    esac
done

# --- paths -----------------------------------------------------------------
SRC_DIR="$(cd "$(dirname "$(readlink -f "$0")")" && pwd)"
DATA_HOME="${XDG_DATA_HOME:-$HOME/.local/share}"
CONFIG_HOME="${XDG_CONFIG_HOME:-$HOME/.config}"
BIN_DIR="$HOME/.local/bin"
LIB_DIR="$DATA_HOME/winx-powermenu"
APP_DIR="$DATA_HOME/applications"
CFG_DIR="$CONFIG_HOME/winx-powermenu"
DESKTOP_ID="winx-powermenu.desktop"

info() { printf '  \033[32m•\033[0m %s\n' "$*"; }
warn() { printf '  \033[33m!\033[0m %s\n' "$*"; }

echo "Installing winx-powermenu …"

# --- copy files ------------------------------------------------------------
mkdir -p "$BIN_DIR" "$LIB_DIR" "$APP_DIR" "$CFG_DIR"

install -m 0755 "$SRC_DIR/bin/winx-powermenu" "$BIN_DIR/winx-powermenu"
info "script  -> $BIN_DIR/winx-powermenu"

install -m 0644 "$SRC_DIR/lib/winx-common.sh" "$LIB_DIR/winx-common.sh"
info "library -> $LIB_DIR/winx-common.sh"

# Desktop file: rewrite Exec to the absolute installed path.
sed "s|^Exec=.*|Exec=$BIN_DIR/winx-powermenu|" \
    "$SRC_DIR/share/applications/$DESKTOP_ID" > "$APP_DIR/$DESKTOP_ID"
chmod 0644 "$APP_DIR/$DESKTOP_ID"
info "launcher-> $APP_DIR/$DESKTOP_ID"

# Config: never clobber an existing one.
if [ -f "$CFG_DIR/config.conf" ]; then
    warn "config  -> $CFG_DIR/config.conf (kept existing)"
else
    install -m 0644 "$SRC_DIR/config/config.conf.example" "$CFG_DIR/config.conf"
    info "config  -> $CFG_DIR/config.conf"
fi

# Refresh KDE's service cache so the launcher is known to kglobalaccel.
if command -v kbuildsycoca6 >/dev/null 2>&1; then
    kbuildsycoca6 --noincremental >/dev/null 2>&1 || true
fi

# --- warn if ~/.local/bin is not on PATH -----------------------------------
case ":$PATH:" in
    *":$BIN_DIR:"*) : ;;
    *) warn "$BIN_DIR is not on your PATH (the Meta+X launcher uses an absolute path, so it still works)." ;;
esac

# --- global shortcut (Meta+X) ----------------------------------------------
if [ "$BIND_SHORTCUT" -eq 1 ]; then
    if command -v kwriteconfig6 >/dev/null 2>&1; then
        kwriteconfig6 --file kglobalshortcutsrc \
            --group "$DESKTOP_ID" --key "_k_friendly_name" "WinX Power User Menu"
        kwriteconfig6 --file kglobalshortcutsrc \
            --group "$DESKTOP_ID" --key "_launch" "$SHORTCUT,none,WinX Power User Menu"
        info "shortcut-> $SHORTCUT bound to the launcher"

        # Reload kglobalaccel so the new shortcut is picked up without logout.
        if systemctl --user restart plasma-kglobalaccel.service >/dev/null 2>&1; then
            info "reloaded kglobalaccel"
        else
            warn "could not reload kglobalaccel automatically — log out and back in to activate $SHORTCUT."
        fi
    else
        warn "kwriteconfig6 not found; set the shortcut manually (see README: 'Binding the shortcut manually')."
    fi
else
    info "skipped shortcut binding (--no-shortcut)"
fi

cat <<EOF

Done.

  • Test it now:        $BIN_DIR/winx-powermenu
  • Keyboard:           press ${SHORTCUT}
  • Panel button:       right-click your panel → Add or Manage Widgets,
                        or pin "WinX Power User Menu" from the app launcher.

If ${SHORTCUT} doesn't respond, see README → "Binding the shortcut manually".
EOF
