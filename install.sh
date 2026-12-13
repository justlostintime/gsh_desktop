#!/bin/bash
# Install the gsh desktop for this user. The login screen then offers two desktops: "gsh desktop" (ours, with its own
# session manager desksession) and "MATE" (MATE's own, as it was, with mate-session); deskchoose runs each program in
# its own kind of session only.
#
#   bin/*                        -> ~/.local/bin
#   share/icons/gsh-desktop.svg  -> ~/.local/share/icons/hicolor/scalable/apps, the gsh logo as the icon gsh-desktop
#   share/*.desktop              -> ~/.config/autostart, in the gsh desktop session only: the settings daemon
#                                   desksettings and the password box deskpolkit start at login after 1 s, deskd after 2 s, the desktop deskicons and
#                                   the screensaver deskscreen after 3 s, the panel deskpanel after 4 s, the launcher
#                                   desklaunch and the menu deskmenu hidden after 5 s. The window list desklist is
#                                   installed but not started: run it when you want it
#   MATE's own                   -> ~/.config/autostart, in the MATE session only: copies of the system's entries of
#                                   mate-settings-daemon, mate-screensaver, mate-power-manager, the volume and network
#                                   icons, MATE's password box (polkit agent) (marked X-GshDesktop-MateOnly), and mate-panel (gsh-mate-panel.desktop,
#                                   taken out of mate-session's required components, which run in both)
#   share/desksettings/*         -> ~/.local/share/gsh-desktop/desksettings: desksettings' plugins
#   share/applications/*.desktop -> ~/.local/share/applications: menu entries (Screensaver, Displays), and the
#                                   window manager and file manager mate-session starts (the settings
#                                   org.mate.session.required-components windowmanager and filemanager): deskwm, and
#                                   caja without its desktop, in the gsh desktop session; marco and caja in the MATE one
#   share/dbus/*.service         -> ~/.local/share/dbus-1/services: D-Bus starts the notification pop-ups at the
#                                   first notification: desknotify in the gsh desktop session, MATE's in the MATE one
#   share/xsessions/*.desktop: the "gsh desktop" choice at the login screen (desksession, the gsh desktop's own
#                                   session manager), and the gsh logo as its icon
#                                   there (slick-greeter's badges). Only root may install them, so install.sh prints
#                                   the sudo commands that do
#
# What it changes of the session is kept first in ~/.gshdesktop (*.before-gsh) and put back by --uninstall.
#
#   ./install.sh              install, or update an installed copy
#   ./install.sh --uninstall  stop the gsh desktop's programs and remove what install.sh put there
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
KEEP="$HOME/.gshdesktop"                                # what was there before, for --uninstall
COMPONENTS=org.mate.session.required-components
MATEONLY="mate-settings-daemon mate-screensaver mate-power-manager mate-volume-control-status-icon nm-applet polkit-mate-authentication-agent-1"
MATEPANEL="$AUTO/gsh-mate-panel.desktop"
XSESSIONS=/usr/share/xsessions                          # the login screen's choice: gshdesktop.desktop
BADGES=/usr/share/slick-greeter/badges                 # the login screen's session icons (Linux Mint's slick-greeter)

if [ "$1" = "--uninstall" ]; then
    for p in deskd desklaunch deskpanel desknotify deskicons deskmenu deskscreen desksettings deskpolkit; do
        [ -x "$BIN/$p" ] && "$BIN/$p" -q 2>/dev/null || true
    done
    [ -n "$XDG_RUNTIME_DIR" ] && [ -f "$XDG_RUNTIME_DIR/desklist-$USER""desk.pid" ] && kill "$(cat "$XDG_RUNTIME_DIR/desklist-$USER""desk.pid")" 2>/dev/null || true
    for k in windowmanager filemanager; do              # mate-session's window manager and file manager as they were
        if [ -f "$KEEP/mate-session-$k.before-gsh" ]; then
            gsettings set $COMPONENTS $k "$(cat "$KEEP/mate-session-$k.before-gsh")" && rm -f "$KEEP/mate-session-$k.before-gsh"
            echo "mate-session's $k is $(gsettings get $COMPONENTS $k) again"
        fi
    done
    if [ -f "$KEEP/mate-session-required-components.before-gsh" ]; then
        gsettings set org.mate.session required-components-list "$(cat "$KEEP/mate-session-required-components.before-gsh")" && rm -f "$KEEP/mate-session-required-components.before-gsh"
        echo "mate-session starts mate-panel itself again"
    fi
    rm -f "$MATEPANEL"
    for e in $MATEONLY; do                              # MATE's entries: the system's again, or the user's own copy
        grep -q "^X-GshDesktop-MateOnly=true" "$AUTO/$e.desktop" 2>/dev/null && rm -f "$AUTO/$e.desktop"
        [ -f "$KEEP/autostart.before-gsh/$e.desktop" ] && mv "$KEEP/autostart.before-gsh/$e.desktop" "$AUTO/$e.desktop"
    done
    rmdir "$KEEP/autostart.before-gsh" 2>/dev/null || true
    for p in $PROGRAMS; do rm -f "$BIN/$p"; done
    for e in $ENTRIES; do rm -f "$AUTO/$e"; done
    for d in $DBUSFILES; do rm -f "$SERVICES/$d"; done
    for a in $APPFILES; do rm -f "$APPS/$a"; done
    for p in $PLUGINFILES; do rm -f "$PLUGINS/$p"; done
    rmdir "$PLUGINS" 2>/dev/null || true
    rm -f "$ICONS/gsh-desktop.svg"
    echo "removed: $(echo $PROGRAMS) from $BIN, $(echo $ENTRIES) from $AUTO, $(echo $DBUSFILES) from $SERVICES"
    GONE=""
    for f in share/xsessions/*.desktop; do
        n=$(basename "$f" .desktop)
        if [ -f "$XSESSIONS/$n.desktop" ]; then GONE="$GONE $XSESSIONS/$n.desktop"; fi
        if [ -f "$BADGES/$n.svg" ]; then GONE="$GONE $BADGES/$n.svg"; fi
    done
    if [ -n "$GONE" ]; then echo "to remove the gsh desktop's choices at the login screen: sudo rm$GONE"; fi
    [ -d "$KEEP" ] && echo "kept: ~/.gshdesktop (the saved desktop, your handlers and the log); delete it to start afresh"
    exit 0
fi
[ -n "$1" ] && { echo "install.sh [--uninstall]" >&2; exit 2; }

mkdir -p "$BIN" "$AUTO" "$SERVICES" "$APPS" "$PLUGINS" "$KEEP"
MATENOTIFY=$(grep -h '^Exec=' $(grep -l '^Name=org.freedesktop.Notifications' /usr/share/dbus-1/services/*.service 2>/dev/null) 2>/dev/null | head -1 | cut -d= -f2-)
for p in $PROGRAMS; do install -m 755 "bin/$p" "$BIN/$p"; done
for e in $ENTRIES; do sed "s#@BINDIR@#$BIN#g" "share/$e" > "$AUTO/$e"; done
for d in $DBUSFILES; do sed "s#@BINDIR@#$BIN#g; s#@MATENOTIFY@#$MATENOTIFY#g; s# --mate \$##" "share/dbus/$d" > "$SERVICES/$d"; done
for a in $APPFILES; do sed "s#@BINDIR@#$BIN#g" "share/applications/$a" > "$APPS/$a"; done
for p in $PLUGINFILES; do install -m 644 "share/desksettings/$p" "$PLUGINS/$p"; done
mkdir -p "$ICONS" && install -m 644 share/icons/gsh-desktop.svg "$ICONS/gsh-desktop.svg"

# MATE's own programs: in the MATE session only (a copy of the system's entry, its program run by deskchoose --mate)
for e in $MATEONLY; do
    [ -f "/etc/xdg/autostart/$e.desktop" ] || continue
    if [ -f "$AUTO/$e.desktop" ] && ! grep -q "^X-GshDesktop-MateOnly=true" "$AUTO/$e.desktop"; then
        mkdir -p "$KEEP/autostart.before-gsh"           # the user's own copy, back at --uninstall
        [ -f "$KEEP/autostart.before-gsh/$e.desktop" ] || mv "$AUTO/$e.desktop" "$KEEP/autostart.before-gsh/$e.desktop"
    fi
    sed "s#^Exec=#Exec=$BIN/deskchoose --mate #" "/etc/xdg/autostart/$e.desktop" > "$AUTO/$e.desktop"
    echo "X-GshDesktop-MateOnly=true" >> "$AUTO/$e.desktop"
done
# mate-panel: mate-session starts its required components in both sessions, so the panel is started from here instead
LIST=$(gsettings get org.mate.session required-components-list)
case "$LIST" in
    *"'panel'"*)
        [ -f "$KEEP/mate-session-required-components.before-gsh" ] || echo "$LIST" > "$KEEP/mate-session-required-components.before-gsh"
        gsettings set org.mate.session required-components-list "$(echo "$LIST" | sed "s/'panel', //; s/, 'panel'//; s/'panel'//")" ;;
esac
PANEL=$(gsettings get $COMPONENTS panel | tr -d "'")
if [ -f "/usr/share/applications/$PANEL.desktop" ]; then
    sed "s#^Exec=#Exec=$BIN/deskchoose --mate #; /^NoDisplay=/d; /^OnlyShowIn=/d" "/usr/share/applications/$PANEL.desktop" > "$MATEPANEL"
    echo "X-GshDesktop-MateOnly=true" >> "$MATEPANEL"
fi
# mate-session's window manager and file manager: ours, each choosing by session
for k in windowmanager:gsh-window-manager filemanager:gsh-file-manager; do
    KEY=${k%%:*}; OURS=${k#*:}
    NOW=$(gsettings get $COMPONENTS $KEY | tr -d "'")
    if [ "$NOW" != "$OURS" ]; then
        [ -f "$KEEP/mate-session-$KEY.before-gsh" ] || echo "$NOW" > "$KEEP/mate-session-$KEY.before-gsh"
        gsettings set $COMPONENTS $KEY "$OURS"
    fi
done

echo "installed: $(echo $PROGRAMS) in $BIN, $(echo $ENTRIES) in $AUTO, $(echo $DBUSFILES) in $SERVICES"
case ":$PATH:" in *":$BIN:"*) ;; *) echo "note: $BIN is not in PATH" ;; esac
for f in share/xsessions/*.desktop; do                   # each choice at the login screen, with the gsh logo beside it
    n=$(basename "$f" .desktop)
    cmp -s "$f" "$XSESSIONS/$n.desktop" || echo "for the \"$(sed -n 's/^Name=//p' "$f")\" choice at the login screen: sudo install -m 644 $PWD/$f $XSESSIONS/$n.desktop"
    if [ -d "$BADGES" ] && ! cmp -s share/icons/gsh-desktop.svg "$BADGES/$n.svg"; then
        echo "for the gsh logo beside it: sudo install -m 644 $PWD/share/icons/gsh-desktop.svg $BADGES/$n.svg"
    fi
done
echo "log out and choose \"gsh desktop\" or \"MATE\" at the login screen; the window list starts when you run it: $BIN/desklist &"
command -v xrandr > /dev/null || echo "note: the Displays window (deskdisplay) and the screen layout need xrandr: sudo apt install x11-xserver-utils"
command -v xsecurelock > /dev/null || echo "note: the gsh desktop locks the screen with xsecurelock: sudo apt install xsecurelock"
