#!/bin/bash
# Install the gsh desktop for this user:
#   bin/*                        -> ~/.local/bin
#   share/gsh-deskd.desktop      -> ~/.config/autostart, deskd starts at login (after 2 s, once the window manager runs)
#
#   ./install.sh              install, or update an installed copy
#   ./install.sh --uninstall  stop deskd and remove what install.sh put there
#
# The installed programs are copies: edit them here and install again.
set -e
cd "$(dirname "$(readlink -f "$0")")"
BIN="${XDG_BIN_HOME:-$HOME/.local/bin}"
AUTO="${XDG_CONFIG_HOME:-$HOME/.config}/autostart"
PROGRAMS=$(ls bin)

if [ "$1" = "--uninstall" ]; then
    [ -x "$BIN/deskd" ] && "$BIN/deskd" -q 2>/dev/null || true
    for p in $PROGRAMS; do rm -f "$BIN/$p"; done
    rm -f "$AUTO/gsh-deskd.desktop"
    echo "removed: $(echo $PROGRAMS) from $BIN, gsh-deskd.desktop from $AUTO"
    exit 0
fi
[ -n "$1" ] && { echo "install.sh [--uninstall]" >&2; exit 2; }

mkdir -p "$BIN" "$AUTO"
for p in $PROGRAMS; do install -m 755 "bin/$p" "$BIN/$p"; done
sed "s#@BINDIR@#$BIN#" share/gsh-deskd.desktop > "$AUTO/gsh-deskd.desktop"
echo "installed: $(echo $PROGRAMS) in $BIN, gsh-deskd.desktop in $AUTO"
case ":$PATH:" in *":$BIN:"*) ;; *) echo "note: $BIN is not in PATH" ;; esac
echo "deskd starts at the next login; to start it now: $BIN/deskd > /dev/null &"
