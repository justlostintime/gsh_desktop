# gsh_desktop

A Linux desktop environment scripted with gsh. Work in progress: X11 inside MATE first.

## Parts

- `bin/deskd` - the desktop daemon. It watches the X11 desktop (windows, the active window, workspaces and the
  light/dark theme), publishes the state as variables in the desktop's segment and runs handler scripts in
  `~/vars/desk/` when something happens. `deskd [-v] [segment]` runs it, `deskd -q [segment]` stops it,
  `deskd -p [segment]` prints what it publishes.

## The desktop segment

- The desktop has its own shmmem segment, `<user>desk`, apart from gsh's sharedmem segment, and its own image,
  `~/vars/<user>desk.image`. gsh is not changed: desktop programs use the shmmem library through their own `Use` line.
- deskd makes the segment (8 MB, 2000 variables) and loads the image when the segment does not exist yet. When it
  ends it frees its own variables (deskwindows, deskactive, deskactivetitle, deskworkspace, deskworkspaces,
  desktheme, deskthemename, deskevent, deskpid) and saves the image, so only what other desktop programs keep there
  lasts. The last program to leave removes the segment.
- A desktop program written as a Gambas script reads it like this:

  ```
  #!/usr/bin/env -S gsh -u --
  Class Shm
  Class ShmMem
  Use "westwood.shmmem:2.4"

  Public Sub Main()
    If Not Exist("/dev/shm/" & User.Name & "desk_Data") Then Return   ' deskd is not running
    Shm.Begin(User.Name & "desk", 0, 0, "", True)                       ' attach only
    Print Shm["deskactivetitle"], Shm["desktheme"]
    Shm.End(False)
  End
  ```

  Check that the segment exists before attaching: attaching to a missing segment crashes the Gambas JIT
  ("Stack mismatch in JIT function") instead of raising an error that Try can catch.
- `gsh -u` scripts open no gsh segment at all, so `#!/usr/bin/env -S gsh -u --` is the line for desktop programs.
  `gsh -S` is not: it runs gsh command lines, and its unnamed segment is not shared even between the lines of one
  script.

## Design

- Dark mode is required throughout.
- X11 inside MATE first.

## Status

- deskd works on its own shmmem segment: events, `-p`, and the image keeping other programs' variables are tested.
- Not packaged yet, and not part of the gsh package.
