#!/bin/bash
# Install the gsh desktop for this user. The login screen then offers two desktops: "gsh desktop" (ours, with its own
# session manager desksession, its desktop name GSH) and "MATE" (MATE's own, as it was). Each starts only the
# startup entries meant for it (OnlyShowIn): ours say GSH, MATE's say MATE, so neither starts the other's.
#
#   bin/*                        -> ~/.local/bin
#   share/icons/gsh-desktop.svg  -> ~/.local/share/icons/hicolor/scalable/apps, the gsh logo as the icon gsh-desktop
#   share/*.desktop              -> ~/.config/autostart, in the gsh desktop only (OnlyShowIn=GSH): the settings daemon
#                                   desksettings, the password box deskpolkit and the notification pop-ups desknotify start at login after 1 s, deskd after 2 s, the desktop deskicons and
#                                   the screensaver deskscreen after 3 s, the panel deskpanel after 4 s, the launcher
#                                   desklaunch and the menu deskmenu hidden after 5 s, the parts list gsh_assets (an
#                                   icon in the panel's tray) after 6 s. The window list desklist is
#                                   installed but not started: run it when you want it. And what the gsh desktop
#                                   needs of the programs the system starts for other desktops only: the keyring
#                                   (passwords, SSH keys, certificates), the on-screen keyboard and the screen reader
#                                   (these two when turned on in the accessibility settings)
#   share/desksettings/*         -> ~/.local/share/gsh-desktop/desksettings: desksettings' plugins
#   share/deskprefs/*            -> ~/.local/share/gsh-desktop/deskprefs: the gsh Settings window's pages
#   share/desktoys/*             -> ~/.local/share/gsh-desktop/desktoys: the desktop toys (gsh Settings installs them)
#   share/desksplash             -> ~/.local/share/gsh-desktop/desksplash.gambas: the first picture at login, compiled
#                                   here by Gambas's gbc3 and gba3 (gambas3-dev-tools); deskgo runs it
#   share/applications/*.desktop -> ~/.local/share/applications: menu entries (Screensaver, Displays: pages of gsh Settings), and the
#                                   window manager desksession starts (its Session/Required): deskwm
#   share/xdg-desktop-portal/*   -> ~/.config/xdg-desktop-portal: which portals answer for the desktop name GSH
#                                   (file dialogs, settings, secrets), the same as MATE's
#   share/xsessions/*.desktop: the "gsh desktop" choice at the login screen (desksession, the gsh desktop's own
#                                   session manager), and the gsh logo as its icon
#                                   there (slick-greeter's badges). Only root may install them, so install.sh prints
#                                   the sudo commands that do
#
# First it checks that what the desktop needs (the file DEPENDS: gsh, Gambas 3.22 or later and the rest) is installed;
# if not, it offers to install it with sudo apt install, or names the package sources to add, and installs nothing.
#
# It changes nothing of MATE's: the MATE session runs as it did before.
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
GONEPROGRAMS="deskdisplay deskchoose"                   # programs of earlier versions: deskdisplay is a page of gsh Settings,
                                                        # deskchoose chose the notification daemon (desknotify now starts at login)
GONEDBUS="org.freedesktop.Notifications.service"        # the D-Bus file that ran deskchoose (in MATE D-Bus now uses MATE's own)
ENTRIES=$(cd share && ls *.desktop)
ICONS="${XDG_DATA_HOME:-$HOME/.local/share}/icons/hicolor/scalable/apps"
SERVICES="${XDG_DATA_HOME:-$HOME/.local/share}/dbus-1/services"
APPS="${XDG_DATA_HOME:-$HOME/.local/share}/applications"
APPFILES=$(cd share/applications && ls *.desktop)
PLUGINS="${XDG_DATA_HOME:-$HOME/.local/share}/gsh-desktop/desksettings"
PLUGINFILES=$(cd share/desksettings && ls)
PAGES="${XDG_DATA_HOME:-$HOME/.local/share}/gsh-desktop/deskprefs"
PAGEFILES=$(cd share/deskprefs && ls)
TOYS="${XDG_DATA_HOME:-$HOME/.local/share}/gsh-desktop/desktoys"
TOYFILES=$(cd share/desktoys && ls)
SPLASH="${XDG_DATA_HOME:-$HOME/.local/share}/gsh-desktop/desksplash.gambas"
KEEP="$HOME/.gshdesktop"                                # the desktop's own data (kept at --uninstall)
PORTALS="${XDG_CONFIG_HOME:-$HOME/.config}/xdg-desktop-portal"
PORTALFILES=$(cd share/xdg-desktop-portal && ls)
XSESSIONS=/usr/share/xsessions                          # the login screen's choice: gshdesktop.desktop
BADGES=/usr/share/slick-greeter/badges                 # the login screen's session icons (Linux Mint's slick-greeter)

if [ "$1" = "--uninstall" ]; then
    for p in deskd desklaunch deskpanel desknotify deskicons deskmenu deskscreen desksettings deskpolkit desktoys gsh_assets; do
        [ -x "$BIN/$p" ] && "$BIN/$p" -q 2>/dev/null || true
    done
    [ -n "$XDG_RUNTIME_DIR" ] && [ -f "$XDG_RUNTIME_DIR/desklist-$USER""desk.pid" ] && kill "$(cat "$XDG_RUNTIME_DIR/desklist-$USER""desk.pid")" 2>/dev/null || true
    for p in $PROGRAMS $GONEPROGRAMS; do rm -f "$BIN/$p"; done
    for e in $ENTRIES; do rm -f "$AUTO/$e"; done
    for d in $GONEDBUS; do rm -f "$SERVICES/$d"; done
    for a in $APPFILES; do rm -f "$APPS/$a"; done
    for p in $PLUGINFILES; do rm -f "$PLUGINS/$p"; done
    for p in $PORTALFILES; do rm -f "$PORTALS/$p"; done
    for p in $PAGEFILES; do rm -f "$PAGES/$p"; done
    for p in $TOYFILES; do rm -f "$TOYS/$p"; done
    rm -f "$SPLASH"
    rmdir "$PLUGINS" "$PAGES" "$TOYS" 2>/dev/null || true
    rm -f "$ICONS/gsh-desktop.svg"
    echo "removed: $(echo $PROGRAMS) from $BIN, $(echo $ENTRIES) from $AUTO"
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

# What the desktop needs (the file DEPENDS) must be installed first: without gsh and Gambas nothing of it can run.
# Missing or too old: offered to apt when it can get them all, else the package sources to add are named.
if command -v dpkg-query > /dev/null; then
    MISSING=""; NOSOURCE=""
    while read -r PKG OP VER; do
        case "$PKG" in ""|"#"*) continue ;; esac
        OP=${OP#(}; VER=${VER%)}
        HAVE=$(dpkg-query -W -f='${Status} ${Version}' "$PKG" 2>/dev/null | sed -n 's/^install ok installed //p')
        if [ -n "$HAVE" ] && { [ -z "$VER" ] || dpkg --compare-versions "$HAVE" "$OP" "$VER"; }; then continue; fi
        MISSING="$MISSING $PKG"
        CAND=$(LC_ALL=C apt-cache policy "$PKG" 2>/dev/null | sed -n 's/^ *Candidate: //p')
        if [ -z "$CAND" ] || [ "$CAND" = "(none)" ] || { [ -n "$VER" ] && ! dpkg --compare-versions "$CAND" "$OP" "$VER"; }; then
            NOSOURCE="$NOSOURCE $PKG"
        fi
    done < DEPENDS
    if [ -n "$MISSING" ]; then
        echo "the gsh desktop needs these, missing or too old:$MISSING"
        if [ -n "$NOSOURCE" ]; then
            echo "apt cannot get:$NOSOURCE"
            echo "add the package sources first: gsh's PPA for gsh, the openSUSE build service (home:gambas:master) for"
            echo "Gambas 3.22 or later; the steps: https://github.com/justlostintime/gsh_desktop/wiki/Installation"
            echo "then run sudo apt update and ./install.sh again"
            exit 1
        fi
        if [ -t 0 ]; then
            printf "install them now with sudo apt install%s? [y/N] " "$MISSING"
            read -r ANSWER
            case "$ANSWER" in
                [yY]*) sudo apt install$MISSING || { echo "apt did not install them: nothing installed" >&2; exit 1; } ;;
                *) echo "nothing installed: run sudo apt install$MISSING, then ./install.sh again"; exit 1 ;;
            esac
        else
            echo "run sudo apt install$MISSING, then ./install.sh again"
            exit 1
        fi
    fi
else
    echo "note: no dpkg here: check by hand that gsh, Gambas 3.22 or later and the rest of the file DEPENDS are installed"
fi

mkdir -p "$BIN" "$AUTO" "$APPS" "$PLUGINS" "$PAGES" "$TOYS" "$KEEP" "$PORTALS"
# each program, page and plugin with its version stamp (stamp.sh)
for p in $PROGRAMS; do ./stamp.sh "bin/$p" "$BIN/$p"; chmod 755 "$BIN/$p"; done
for p in $GONEPROGRAMS; do rm -f "$BIN/$p"; done
for e in $ENTRIES; do sed "s#@BINDIR@#$BIN#g" "share/$e" > "$AUTO/$e"; done
for d in $GONEDBUS; do rm -f "$SERVICES/$d"; done
for a in $APPFILES; do sed "s#@BINDIR@#$BIN#g" "share/applications/$a" > "$APPS/$a"; done
for p in $PLUGINFILES; do ./stamp.sh "share/desksettings/$p" "$PLUGINS/$p"; chmod 644 "$PLUGINS/$p"; done
for p in $PAGEFILES; do ./stamp.sh "share/deskprefs/$p" "$PAGES/$p"; chmod 644 "$PAGES/$p"; done
for p in $TOYFILES; do ./stamp.sh "share/desktoys/$p" "$TOYS/$p"; chmod 644 "$TOYS/$p"; done
for p in $PORTALFILES; do install -m 644 "share/xdg-desktop-portal/$p" "$PORTALS/$p"; done
mkdir -p "$ICONS" && install -m 644 share/icons/gsh-desktop.svg "$ICONS/gsh-desktop.svg"
STOCK=/usr/lib/gambas3/gb.form.stock.gambas             # Gambas's icon sets, those not there yet (Gambas makes them here)
[ -r "$STOCK" ] || STOCK=/usr/lib64/gambas3/gb.form.stock.gambas   # Fedora
for s in gambas gambas-dark gambas-glass gambas-glass-dark gambas-mono gambas-mono-dark gambas-thin gambas-thin-dark; do
    if [ -r "$STOCK" ] && [ ! -e "$HOME/.local/share/icons/$s" ] && [ ! -e "/usr/share/icons/$s" ]; then
        nice "$STOCK" "$s" > /dev/null 2>&1 || echo "note: the icon set $s could not be made"
    fi
done
if command -v gbc3 > /dev/null && command -v gba3 > /dev/null; then   # the first picture at login, for this Gambas
    T=$(mktemp -d)
    cp -r share/desksplash "$T/desksplash"
    if ! { gbc3 -a "$T/desksplash" > /dev/null && gba3 -o "$SPLASH" "$T/desksplash" > /dev/null; }; then
        echo "note: desksplash (the first picture at login) did not compile"
    fi
    rm -rf "$T"
else
    echo "note: no first picture at login without Gambas's compiler tools: sudo apt install gambas3-dev-tools, then install again"
fi

echo "installed: $(echo $PROGRAMS) in $BIN, $(echo $ENTRIES) in $AUTO"
case ":$PATH:" in *":$BIN:"*) ;; *) echo "note: $BIN is not in PATH" ;; esac
for f in share/xsessions/*.desktop; do                   # each choice at the login screen, with the gsh logo beside it
    n=$(basename "$f" .desktop)
    cmp -s "$f" "$XSESSIONS/$n.desktop" || echo "for the \"$(sed -n 's/^Name=//p' "$f")\" choice at the login screen: sudo install -m 644 $PWD/$f $XSESSIONS/$n.desktop"
    if [ -d "$BADGES" ] && ! cmp -s share/icons/gsh-desktop.svg "$BADGES/$n.svg"; then
        echo "for the gsh logo beside it: sudo install -m 644 $PWD/share/icons/gsh-desktop.svg $BADGES/$n.svg"
    fi
done
echo "log out and choose \"gsh desktop\" or \"MATE\" at the login screen; the window list starts when you run it: $BIN/desklist &"
command -v xrandr > /dev/null || echo "note: the Displays page of gsh Settings and the screen layout need xrandr: sudo apt install x11-xserver-utils"
command -v picom > /dev/null || echo "note: the gsh desktop's compositor is picom: sudo apt install picom"
command -v glxinfo > /dev/null || echo "note: the compositor checks for software OpenGL with glxinfo: sudo apt install mesa-utils"
command -v dm-tool > /dev/null || command -v xsecurelock > /dev/null || echo "note: without LightDM's login screen the gsh desktop locks the screen with xsecurelock: sudo apt install xsecurelock"
