# gsh_desktop

A Linux desktop environment scripted with gsh. Work in progress: X11 inside MATE first.

## Parts

- `bin/deskd` - the desktop daemon. It watches the X11 desktop (windows, the active window, workspaces and the
  light/dark theme), publishes the state as shared variables and runs handler scripts in `~/vars/desk/` when
  something happens. `deskd [-v] [segment]` runs it, `deskd -q [segment]` stops it.

## Design

- The desktop gets its own shared memory segment and image, through the shmmem library (`Use "westwood.shmmem:2.4"`
  in its own scripts); gsh itself keeps using sharedmem and its normal segment, unchanged.
- Dark mode is required throughout.

## Status

- deskd still publishes into the gsh SharedMem segment; moving it to its own shmmem segment is next.
- Not packaged yet, and not part of the gsh package.
