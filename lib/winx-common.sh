#!/usr/bin/env bash
# winx-common.sh — shared helpers for winx-powermenu
# Sourced by the main `winx-powermenu` script. No side effects on source.
#
# Everything here is detection-based so the project stays immutable-safe:
# we never assume a specific binary is present, we look for whatever the
# running system (Bazzite / KDE Plasma 6) actually ships.

# ---------------------------------------------------------------------------
# Tiny primitives
# ---------------------------------------------------------------------------

# winx_have CMD -> 0 if CMD is an executable on PATH
winx_have() { command -v "$1" >/dev/null 2>&1; }

# winx_first CMD...  -> prints the first CMD found on PATH, returns 1 if none
winx_first() {
    local c
    for c in "$@"; do
        if winx_have "$c"; then
            printf '%s\n' "$c"
            return 0
        fi
    done
    return 1
}

# winx_log MESSAGE  -> stderr log, prefixed
winx_log() { printf 'winx-powermenu: %s\n' "$*" >&2; }

# winx_notify TITLE BODY  -> desktop notification if notify-send exists (best effort)
winx_notify() {
    winx_have notify-send && notify-send -a "WinX Power Menu" "$1" "${2:-}" 2>/dev/null || true
}

# winx_error BODY  -> show an error via the GUI if possible, else stderr
winx_error() {
    if winx_have kdialog; then
        kdialog --title "WinX Power Menu" --error "$1" 2>/dev/null || true
    else
        winx_log "ERROR: $1"
    fi
}

# ---------------------------------------------------------------------------
# D-Bus (Qt6 ships qdbus6; some distros symlink qdbus)
# ---------------------------------------------------------------------------

# winx_qdbus -> prints the qdbus binary to use, or returns 1
winx_qdbus() { winx_first qdbus6 qdbus-qt6 qdbus; }

# ---------------------------------------------------------------------------
# Terminal detection + "run and hold" launcher
# ---------------------------------------------------------------------------
# Bazzite's KDE image defaulted to Ptyxis, then moved back to Konsole in 2026,
# so we detect whichever is present. The user may override with $WINX_TERMINAL.

# winx_detect_terminal -> prints a terminal binary name
winx_detect_terminal() {
    if [ -n "${WINX_TERMINAL:-}" ]; then
        printf '%s\n' "$WINX_TERMINAL"
        return 0
    fi
    # Order of preference: current Bazzite default, then older default, then common ones.
    winx_first konsole ptyxis alacritty kitty wezterm foot gnome-terminal xterm
}

# winx_run_in_terminal_hold "shell command string"
# Opens a visible terminal window, runs the command via a login shell, and
# keeps the window open afterwards so output (e.g. `ujust update`) stays
# readable. The pause is implemented inside the shell so it is portable
# across terminals that lack a --hold style flag.
winx_run_in_terminal_hold() {
    local user_cmd="$1"
    local term
    term="$(winx_detect_terminal)" || {
        winx_error "No terminal emulator found. Install Konsole or set WINX_TERMINAL."
        return 1
    }

    # Inner script: run the command, then wait for a keypress before closing.
    local inner
    inner='echo "==> running: '"${user_cmd//\"/\\\"}"'"; echo;'
    inner+=' '"$user_cmd"'; status=$?; echo;'
    inner+=' if [ $status -eq 0 ]; then echo "[done]"; else echo "[exited with status $status]"; fi;'
    inner+=' echo; read -n1 -s -r -p "Press any key to close this window..."; echo'

    case "$(basename "$term")" in
        konsole)
            # --hold is a belt-and-braces guard in case the inner read is skipped.
            setsid "$term" --hold -e bash -lc "$inner" >/dev/null 2>&1 &
            ;;
        ptyxis)
            # Ptyxis uses `-- PROGRAM ARGS` to run a custom command.
            setsid "$term" -- bash -lc "$inner" >/dev/null 2>&1 &
            ;;
        gnome-terminal)
            setsid "$term" -- bash -lc "$inner" >/dev/null 2>&1 &
            ;;
        *)
            # alacritty, kitty, wezterm, foot, xterm, … all accept `-e CMD ARGS`.
            setsid "$term" -e bash -lc "$inner" >/dev/null 2>&1 &
            ;;
    esac
}

# winx_launch "shell command string"
# Fire-and-forget launch of a GUI program, detached from this script so the
# menu process can exit immediately.
winx_launch() {
    setsid bash -lc "$1" >/dev/null 2>&1 &
}

# ---------------------------------------------------------------------------
# Menu backend detection
# ---------------------------------------------------------------------------
# Default backend is kdialog (always present on KDE Plasma, native Qt, works
# on Wayland, zero extra dependencies). If the user has installed rofi
# (rofi-wayland) we use it for a nicer dmenu-style list. Override with
# $WINX_BACKEND = kdialog | rofi.

# winx_detect_backend -> prints "rofi" or "kdialog"
winx_detect_backend() {
    case "${WINX_BACKEND:-auto}" in
        rofi)    printf 'rofi\n';    return 0 ;;
        kdialog) printf 'kdialog\n'; return 0 ;;
    esac
    if winx_have rofi; then printf 'rofi\n'; else printf 'kdialog\n'; fi
}
