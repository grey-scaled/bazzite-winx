# WinX Power User Menu for KDE Plasma 6 (Bazzite / Fedora Atomic)

A lightweight recreation of the Windows 10/11 **`Win + X`** *Power User* menu for
**KDE Plasma 6 on Wayland**, built for immutable distros like
[Bazzite](https://bazzite.gg). Press **`Meta + X`** and get a quick menu of the
things that menu gives you on Windows — software management, task manager,
terminal, update, and power/session controls — mapped to their native Bazzite/KDE
equivalents.

- **Zero mandatory dependencies.** Uses only what Plasma 6 already ships
  (`kdialog`, `qdbus6`, `kwriteconfig6`). Optionally uses `rofi` for a nicer
  list if you have it.
- **100% user-space.** Everything installs under `~/.local` and `~/.config`, so
  `rpm-ostree` / Bazzite image updates never touch or wipe it.
- **Detection, not assumptions.** Finds whichever terminal (Konsole *or*
  Ptyxis), software store (Bazaar *or* Discover) and task manager you actually
  have installed.

---

## Menu items

| Item | Runs | Notes |
|------|------|-------|
| **Apps & Features** | Bazaar → Discover | Bazzite's graphical software store |
| **Task Manager** | Plasma System Monitor → Mission Center | |
| **Terminal** | Konsole → Ptyxis → … | auto-detected |
| **File Manager** | Dolphin | |
| **Settings** | System Settings | |
| **System Update** | `ujust update` in a held-open terminal | watch the progress, window stays open when done |
| **Lock Screen** | `loginctl lock-session` | |
| **Sign Out / Restart / Shut Down** | KDE session manager (`org.kde.LogoutPrompt`) | shows Plasma's native confirmation dialog |
| **Sleep** | `systemctl suspend` | |

All of this is configurable — see [Configuration](#configuration).

---

## Install

```bash
git clone https://github.com/YOUR_USERNAME/winx-powermenu.git
cd winx-powermenu
./install.sh
```

That copies the files into user-space and binds **`Meta + X`**. Test it with:

```bash
~/.local/bin/winx-powermenu
```

Options:

```bash
./install.sh --shortcut "Meta+Shift+X"   # use a different key
./install.sh --no-shortcut               # don't touch global shortcuts
```

### What gets installed

```
~/.local/bin/winx-powermenu                        # the menu script
~/.local/share/winx-powermenu/winx-common.sh       # shared helpers
~/.local/share/applications/winx-powermenu.desktop # launcher (for the shortcut + panel)
~/.config/winx-powermenu/config.conf               # your config (kept on reinstall)
```

### Uninstall

```bash
./uninstall.sh            # remove everything but keep your config
./uninstall.sh --purge    # remove the config too
```

---

## Triggers

### 1. Keyboard — `Meta + X`

`install.sh` registers the shortcut by adding a `_launch` entry for the
launcher `.desktop` file to `~/.config/kglobalshortcutsrc` and reloading
`plasma-kglobalaccel`. This is the modern Plasma 6 mechanism (KHotkeys was
removed in Plasma 6, so custom-command shortcuts are attached to a `.desktop`
application entry instead).

#### Binding the shortcut manually

If `Meta + X` doesn't respond after install (Plasma occasionally needs a
re-login to pick up hand-written shortcut entries), bind it through the GUI —
this is the most reliable route:

1. **System Settings → Keyboard → Shortcuts**
2. Search for **WinX Power User Menu** in the list (it's registered as an
   application shortcut).
3. Click it, press **`Meta + X`**, and **Apply**.

> If you don't see it listed, run `kbuildsycoca6` once (or log out/in) so KDE
> re-reads `~/.local/share/applications`.

### 2. Clicking from the panel (the "start menu" trigger)

Plasma 6 does **not** let you rebind the *right-click* of the Kickoff/application
launcher — that context menu is owned by the launcher widget. The clean, native
way to get a one-click trigger next to your start button is a dedicated panel
icon:

1. **Right-click the panel → Enter Edit Mode → Add Widgets → Icons-only Task
   Manager** *(or the plain **Icon** widget)*.
2. Drag it next to your Kickoff icon.
3. Point it at **WinX Power User Menu** (search for it) or at
   `~/.local/bin/winx-powermenu`.

Now a single click on that icon opens the same menu — effectively a "Power User"
button adjacent to your start menu. (You can also just pin *WinX Power User
Menu* to the Task Manager from the app launcher.)

---

## Configuration

Edit `~/.config/winx-powermenu/config.conf` (plain bash, all keys optional):

```bash
WINX_BACKEND=auto             # auto | rofi | kdialog
WINX_TERMINAL=konsole         # leave unset to auto-detect
WINX_UPDATE_CMD="ujust update"
WINX_POWER_PROMPT=true        # true = native confirm dialog, false = immediate
```

### Custom menu layout

Redefine the whole menu in the config. Each entry is either a built-in id, a
custom command, or a divider:

```bash
WINX_MENU=(
    "store|Apps & Features"
    "taskmgr|Task Manager"
    "terminal|Terminal"
    "custom|Steam Big Picture|steam -gamepadui"   # any command you like
    "sep|"
    "update|System Update  (ujust update)"
    "sep|"
    "lock|Lock Screen"
    "logout|Sign Out"
    "sleep|Sleep"
    "reboot|Restart"
    "shutdown|Shut Down"
)
```

Built-in ids: `store` `taskmgr` `terminal` `files` `settings` `update` `lock`
`logout` `sleep` `reboot` `shutdown`. `sep|` draws a divider.

### Using rofi instead of kdialog

The default backend is **kdialog** (ships with Plasma, native Qt, Wayland-ready,
no install needed). If you prefer a dmenu-style list and have `rofi`
(`rofi-wayland` on KDE Wayland), it's used automatically — or force it with
`WINX_BACKEND=rofi`.

> On an immutable system, prefer a Flatpak or a Homebrew (`brew`) rofi rather
> than layering with `rpm-ostree`, to keep the base image clean. kdialog needs
> nothing, which is why it's the default.

---

## How the power actions work

Session/power actions go through KDE's own session manager over D-Bus, so they
behave exactly like clicking them in Kickoff:

```bash
# Native confirmation dialog (default, WINX_POWER_PROMPT=true)
qdbus6 org.kde.LogoutPrompt /LogoutPrompt promptShutDown   # / promptReboot / promptLogout

# Immediate, no prompt (WINX_POWER_PROMPT=false)
qdbus6 org.kde.Shutdown /Shutdown org.kde.Shutdown.logoutAndShutdown
qdbus6 org.kde.Shutdown /Shutdown org.kde.Shutdown.logoutAndReboot
qdbus6 org.kde.Shutdown /Shutdown org.kde.Shutdown.logout
```

Sleep uses `systemctl suspend`; lock uses `loginctl lock-session`.

---

## Requirements

- KDE Plasma 6 (Wayland or X11)
- `kdialog`, `qdbus6`, `kwriteconfig6`, `kbuildsycoca6` — all part of Plasma 6
- `ujust` for the update item (present on Bazzite/uBlue)
- *(optional)* `rofi` for the alternative menu backend

## License

MIT — see [LICENSE](LICENSE).
