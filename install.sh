#!/bin/bash
# Install the gsh desktop for this user:
#   bin/*                        -> ~/.local/bin
#   share/icons/gsh-desktop.svg  -> ~/.local/share/icons/hicolor/scalable/apps, the gsh logo as the icon gsh-desktop
#   share/*.desktop              -> ~/.config/autostart: the settings daemon desksettings starts at login after 1 s
#                                   (in place of mate-settings-daemon, which it turns off from the next login),
#                                   deskd after 2 s (once the window manager
#                                   runs), the desktop deskicons and the screensaver deskscreen after 3 s (deskicons
#                                   turns caja's desktop off, deskscreen mate-screensaver once xsecurelock is there), the panel
#                                   deskpanel after 4 s, the launcher desklaunch and the menu deskmenu hidden after 5 s.
#                                   The window list desklist is installed but not started: run it when you want it
#   share/desksettings/*         -> ~/.local/share/gsh-desktop/desksettings: desksettings' plugins
#   share/applications/*.desktop -> ~/.local/share/applications: menu entries (Screensaver, under Preferences)
#   share/dbus/*.service         -> ~/.local/share/dbus-1/services: D-Bus starts desknotify, the notification
#                                   pop-ups, when a program sends the first notification (instead of MATE's daemon)
#
#   ./install.sh              install, or update an installed copy
#   ./install.sh --uninstall  stop deskd and remove what install.sh put there
#
# The installed programs are copies: edit them here and install again.
#
# Copyright (C) 2026 Brian G - part of gsh_desktop, GNU General Public License version 2 or later, see LICENSE
# SPDX-License-Identifier: GPL-2.0-or-later
set -e
cd "$(dirname "$(readlink -f "$0")")"
BIN="${XDG_BIN_HOME:-$HOME/.local/bin}"
AUTO="${XDG_CONFIG_HOME:-$HOME/.config}/autostart"
PROGRAMS=$(ls bin)
ENTRIES=$(cd share && ls *.desktop)
ICONS="${XDG_DATA_HOME:-$HOME/.local/share}/icons/hicolor/scalable/apps"
SERVICES="${XDG_DATA_HOME:-$HOME/.local/share}/dbus-1/services"
DBUSFILES=$(cd share/dbus && ls *.service)
APPS="${XDG_DATA_HOME:-$HOME/.local/share}/applications"
APPFILES=$(cd share/applications && ls *.desktop)
PLUGINS="${XDG_DATA_HOME:-$HOME/.local/share}/gsh-desktop/desksettings"
PLUGINFILES=$(cd share/desksettings && ls)
MATESAVER="$AUTO/mate-screensaver.desktop"
MATEPOWER="$AUTO/mate-power-manager.desktop"
MATESETTINGS="$AUTO/mate-settings-daemon.desktop"

if [ "$1" = "--uninstall" ]; then
    [ -x "$BIN/deskd" ] && "$BIN/deskd" -q 2>/dev/null || true
    for p in $PROGRAMS; do rm -f "$BIN/$p"; done
    [ -x "$BIN/desklaunch" ] && "$BIN/desklaunch" -q 2>/dev/null || true
    [ -x "$BIN/deskpanel" ] && "$BIN/deskpanel" -q 2>/dev/null || true
    [ -x "$BIN/desknotify" ] && "$BIN/desknotify" -q 2>/dev/null || true
    [ -x "$BIN/deskicons" ] && "$BIN/deskicons" -q 2>/dev/null || true
    [ -x "$BIN/deskmenu" ] && "$BIN/deskmenu" -q 2>/dev/null || true
    [ -x "$BIN/deskscreen" ] && "$BIN/deskscreen" -q 2>/dev/null || true
    [ -x "$BIN/desksettings" ] && "$BIN/desksettings" -q 2>/dev/null || true
    gsettings set org.mate.SettingsDaemon.plugins.xsettings active true 2>/dev/null || true   # MATE's settings manager again
    gsettings set org.mate.SettingsDaemon.plugins.xrandr active true 2>/dev/null || true      # MATE's screen layout again
    gsettings set org.mate.SettingsDaemon.plugins.keyboard active true 2>/dev/null || true    # MATE's keyboard settings again
    gsettings set org.mate.SettingsDaemon.plugins.mouse active true 2>/dev/null || true       # MATE's mouse settings again
    gsettings set org.mate.SettingsDaemon.plugins.keybindings active true 2>/dev/null || true # MATE's custom shortcuts again
    gsettings set org.mate.SettingsDaemon.plugins.media-keys active true 2>/dev/null || true  # MATE's media keys again
    gsettings set org.mate.SettingsDaemon.plugins.xrdb active true 2>/dev/null || true        # MATE's X resources again
    gsettings set org.mate.SettingsDaemon.plugins.clipboard active true 2>/dev/null || true   # MATE's clipboard manager again
    gsettings set org.mate.SettingsDaemon.plugins.housekeeping active true 2>/dev/null || true  # MATE's low disk warning again
    grep -q "^X-GshDesktop-Disabled=deskscreen" "$MATESAVER" 2>/dev/null && rm -f "$MATESAVER" && echo "mate-screensaver starts again at the next login"
    grep -q "^X-GshDesktop-Disabled=deskd" "$MATEPOWER" 2>/dev/null && rm -f "$MATEPOWER" && echo "mate-power-manager starts again at the next login"
    grep -q "^X-GshDesktop-Disabled=desksettings" "$MATESETTINGS" 2>/dev/null && rm -f "$MATESETTINGS" && echo "mate-settings-daemon starts again at the next login"
    gsettings set org.mate.background show-desktop-icons true 2>/dev/null || true   # caja draws the desktop again
    [ -n "$XDG_RUNTIME_DIR" ] && [ -f "$XDG_RUNTIME_DIR/desklist-$USER""desk.pid" ] && kill "$(cat "$XDG_RUNTIME_DIR/desklist-$USER""desk.pid")" 2>/dev/null || true
    for e in $ENTRIES; do rm -f "$AUTO/$e"; done
    for d in $DBUSFILES; do rm -f "$SERVICES/$d"; done
    for a in $APPFILES; do rm -f "$APPS/$a"; done
    for p in $PLUGINFILES; do rm -f "$PLUGINS/$p"; done
    rmdir "$PLUGINS" 2>/dev/null || true
    rm -f "$ICONS/gsh-desktop.svg"
    echo "removed: $(echo $PROGRAMS) from $BIN, $(echo $ENTRIES) from $AUTO, $(echo $DBUSFILES) from $SERVICES"
    [ -d "$HOME/.gshdesktop" ] && echo "kept: ~/.gshdesktop (the saved desktop, your handlers and the log); delete it to start afresh"
    exit 0
fi
[ -n "$1" ] && { echo "install.sh [--uninstall]" >&2; exit 2; }

mkdir -p "$BIN" "$AUTO" "$SERVICES" "$APPS" "$PLUGINS"
for p in $PROGRAMS; do install -m 755 "bin/$p" "$BIN/$p"; done
for e in $ENTRIES; do sed "s#@BINDIR@#$BIN#" "share/$e" > "$AUTO/$e"; done
for d in $DBUSFILES; do sed "s#@BINDIR@#$BIN#" "share/dbus/$d" > "$SERVICES/$d"; done
for a in $APPFILES; do sed "s#@BINDIR@#$BIN#" "share/applications/$a" > "$APPS/$a"; done
for p in $PLUGINFILES; do install -m 644 "share/desksettings/$p" "$PLUGINS/$p"; done
mkdir -p "$ICONS" && install -m 644 share/icons/gsh-desktop.svg "$ICONS/gsh-desktop.svg"
echo "installed: $(echo $PROGRAMS) in $BIN, $(echo $ENTRIES) in $AUTO, $(echo $DBUSFILES) in $SERVICES"
case ":$PATH:" in *":$BIN:"*) ;; *) echo "note: $BIN is not in PATH" ;; esac
echo "desksettings, deskd, deskicons, deskscreen, deskpanel, desklaunch and deskmenu start at the next login; to start them now: $BIN/desksettings & $BIN/deskd > /dev/null & $BIN/deskicons & $BIN/deskscreen & $BIN/deskpanel & $BIN/desklaunch --hidden & $BIN/deskmenu --hidden &"
command -v xrandr > /dev/null || echo "note: the Displays window (deskdisplay) and the screen layout need xrandr: sudo apt install x11-xserver-utils"
command -v xsecurelock > /dev/null || echo "note: the screensaver locks with xsecurelock: sudo apt install xsecurelock (until then mate-screensaver stays)"
echo "the window list starts when you run it: $BIN/desklist &"
echo "desknotify starts with the first notification; if MATE's notification daemon runs now, it takes over at the next login"
