# qvwm-flat

A patch for the window manager qvwm that replaces its Windows 95 look with a flat one, and a script that builds it as an extension for Tiny Core Linux (x86_64).

The patch adds four things to qvwm 1.1.12:

- **Flat drawing.** Window frames, title buttons, taskbar, menus and dialogs lose their raised 3D edges. The title buttons are drawn as thin line symbols; the close button turns red under the pointer.
- **Hover highlights.** The title buttons, the Start button and the taskbar buttons of windows that are not active change colour while the pointer is over them.
- **Rounded window corners**, with a radius you set. Maximised windows stay square.
- **Colours for every part**, so that a light and a dark theme are possible. Both themes come with the extension.
- **Smooth text.** Title bars, menus, taskbar, dialogs and icon labels can be drawn in a TrueType font with smoothed edges instead of the old X bitmap fonts. The extension brings the font Selawik and both themes use it.

It also repairs one fault of qvwm itself: after a restart requested with the signal `SIGHUP`, qvwm ignored every further such request. Switching the theme uses that signal, so without the repair only the first switch after each login worked.

What it does not do: there is no translucency or blur, the Start button stays on the left and the start menu stays a cascading list.

## Contents

| File | What it is |
| --- | --- |
| [qvwm-flat.patch](qvwm-flat.patch) | The changes to the qvwm source, 24 files |
| [build-qvwm-flat.sh](build-qvwm-flat.sh) | Fetches the source and the font, applies the patch, builds and packs `qvwm-flat.tcz` |
| [themes/flat-light.qvwm-theme](themes/flat-light.qvwm-theme) | Light theme |
| [themes/flat-dark.qvwm-theme](themes/flat-dark.qvwm-theme) | Dark theme |

## Build

On a Linux PC with Docker, in this folder:

```sh
docker run --rm -v "$PWD":/work -w /work ubuntu:24.04 bash build-qvwm-flat.sh
```

This writes `qvwm-flat.tcz`, `qvwm-flat.tcz.dep` and `qvwm-flat.tcz.md5.txt`.

The source is fetched from [asveikau/qvwm](https://github.com/asveikau/qvwm) at a fixed commit, which is qvwm 1.1.12 with the fixes of Ivan Kurmanov (patch level 9-IKu) and changes for current compilers.

The font is fetched from [microsoft/Selawik](https://github.com/microsoft/Selawik), release 1.01. The script checks both downloads against fixed checksums. The font files are not part of this repository; they are in the extension it builds.

## Use on Tiny Core Linux

The extension takes the place of Tiny Core's own `qvwm` extension. It installs the same files in the same places, so load one of the two, not both.

**With the installer ISO.** Put the three result files next to `build-tc-iso.sh` from [tinycore-uefi-installer](https://github.com/picpp/tinycore-uefi-installer) before building the ISO. The installer's desktop choice `qvwm` then installs this extension and sets up the flat look.

**By hand, on an installed system** that already runs the `qvwm` desktop from that installer:

1. Copy the three files to the device and put them into the extension folder:

```sh
cp qvwm-flat.tcz qvwm-flat.tcz.dep qvwm-flat.tcz.md5.txt /etc/sysconfig/tcedir/optional/
```

2. In `/etc/sysconfig/tcedir/onboot.lst`, replace the line `qvwm.tcz` with `qvwm-flat.tcz`:

```sh
sed -i 's/^qvwm\.tcz$/qvwm-flat.tcz/' /etc/sysconfig/tcedir/onboot.lst
```

3. Restart, log in, and run `qvwm-setup.sh` from tinycore-uefi-installer again. It finds the flat themes and sets them up. Then log out and in once more, or restart.

## Light and dark

`qvwm-setup.sh` installs the command `tc-theme` and the menu **Start → Settings → Appearance**:

```sh
tc-theme dark
tc-theme light
tc-theme classic
tc-theme toggle
```

`classic` brings back qvwm's own look: it loads qvwm's default theme, which sets neither `FlatStyle` nor `SmoothFont`. `toggle` changes between light and dark; from classic it goes to dark.

The choice is kept in `~/.tc-theme`. Switching restarts qvwm in place; open windows stay open.

The dark mode paints the desktop in the dark theme's `DesktopColor`; the light and the classic mode keep the Tiny Core background. `tc-theme background` paints the background for the current mode again.

The mode changes what qvwm draws: frames, title bars, taskbar, menus, dialogs. The inside of each program keeps its own colours.

## Font

Windows 11 uses the font Segoe UI, which belongs to Microsoft and may not be passed on. Selawik is Microsoft's own open font with the same letter widths, made as a stand-in for it. The letter shapes are close to Segoe UI but not identical.

The extension installs five weights of Selawik in `/usr/local/share/qvwm/fonts`. Both themes name the regular one at 13 pixels:

```
SmoothFont = "/usr/local/share/qvwm/fonts/selawk.ttf:13"
```

Remove that line from a theme to get the bitmap fonts back. Only qvwm uses the font: it is not installed for other programs, whose text stays as it was.

Under each desktop icon, qvwm paints the label on a small box in the theme's `DesktopColor`. On a background picture that box is visible. This is qvwm's own behaviour and the patch does not change it.

## Settings the patch adds

They go into the `[Variables]` section of a theme or of `~/.qvwmrc`.

| Setting | Meaning | Default |
| --- | --- | --- |
| `FlatStyle` | `True` turns the flat drawing on. With `False` qvwm looks and behaves as before | `False` |
| `CornerRadius` | Radius of the window corners in pixels, at most 16. `0` means square. Only with `FlatStyle` | `0` |
| `FlatBorderColor` | The one pixel outline of windows, menus and dialogs, separators, and the pressed state of title buttons | dark grey |
| `FlatAccentColor` | The short bar under the icon of the active window's taskbar button, and pressed dialog buttons | blue |
| `FlatCloseColor` | Background of the close button while the pointer is over it or it is pressed | red |
| `FlatHoverColor` | Background of the minimise and maximise buttons while the pointer is over them | grey |
| `ButtonHoverColor` | Background of the Start button and of taskbar buttons while the pointer is over them. The active window's button keeps `ButtonActiveColor` | grey |
| `SmoothFont` | Font for all text qvwm draws. Either a font file and a size in pixels, `"/folder/font.ttf:13"`, or a fontconfig pattern such as `"Sans:pixelsize=13"`. Works with or without `FlatStyle` | not set: bitmap fonts |
| `SmoothBoldFont` | The same for the active window's taskbar button, used when `UseBoldFont` is `True`. Without it that button uses `SmoothFont` | not set |

All other colours are qvwm's existing settings. In flat mode the title buttons take the title bar's colours, and the taskbar buttons use `ButtonColor` and `ButtonActiveColor`.

If the font named by `SmoothFont` cannot be opened, qvwm prints a message and draws text in the bitmap fonts. A file path is the reliable form: a pattern is matched against the fonts the system has installed and silently gives a different font when the wanted one is missing.

## Status

Everything below was tested on 31 December 2026. Nothing was tested on real hardware.

With the current version, which has smooth text:

- **In the QEMU emulator with UEFI firmware, on Tiny Core 17.1:** an installer ISO built with the extension; the installer's choice "qvwm (flat look, light and dark)"; the first start into the light desktop with text in Selawik; opening a terminal with the Windows key and the arrow keys; `tc-theme dark`, `tc-theme light` and `tc-theme dark` again in the same session, each taking effect while the terminal stayed open; a restart, after which the dark mode was still set.
- **That the text really is Selawik, on Tiny Core in the emulator:** with the font file's name changed in the setting, qvwm fell back to the bitmap fonts and the text looked different.
- **On a virtual screen on the build PC, not on Tiny Core:** smooth text in title bars, the start menu, taskbar buttons, the clock and icon labels, in both themes; a window title with the letter ö; a title too long for its taskbar button; three theme switches in a row.
- **The classic choice, in the same emulator with a later ISO and the same extension:** the menu entry Classic under Start → Settings → Appearance, chosen with the keyboard; `tc-theme light` and `tc-theme classic` in a terminal that stayed open; `tc-theme toggle` from classic, which went to dark; a restart, which kept the classic look.
- **Hover highlights, on the virtual screen on the build PC:** in both themes, the pointer over minimise, maximise and close, over the Start button and over the taskbar button of a window that is not active; the active window's taskbar button, which does not change; a pressed title button, which is darker than a hovered one; a button pressed, left with the button held, and released; and a window minimised through its button and restored, whose button is not left highlighted.
- **Hover highlights and the accent bar, on Tiny Core 17.1 in the emulator:** an installation from an ISO with this extension; the pointer over the close button (red) and over the maximise button (grey); the accent bar at the left under the icon of the active window's taskbar button. The Start button's highlight was not confirmed there: in the light theme it is a small change in brightness, and the full-screen picture did not show it clearly.
- **Build:** `build-qvwm-flat.sh` ran from a fresh copy of the source and produced the extension used in the emulator test.

With the version before smooth text, and not repeated since:

- **On the virtual screen:** rounded corners, the title buttons in pressed state, maximising and restoring a window, the task switcher, tooltips, the exit dialog in both themes, and the desktop that `qvwm-setup.sh` writes.
- **Unchanged behaviour without `FlatStyle`:** the patched and the unpatched program drew the same picture, pixel for pixel, for a desktop with two windows and the classic settings.

Two faults found while testing, both repaired:

- Until this version, only the first theme switch after a login took effect. The cause was the `SIGHUP` fault of qvwm described at the top. The earlier tests had switched only once per login and so missed it.
- A first version of smooth text looked the font up by name in a folder. Whether that worked on Tiny Core could not be shown, so the font is now opened by its file path.

Not tested:

- The Docker command as written. The build ran with the same Ubuntu 24.04 packages unpacked by hand.
- The steps under "By hand, on an installed system".
- The menu entries Light and Dark. The entry Classic was used; the switches to light and dark were done with the command.
- The taskbar at the top, left or right edge in flat mode, resizing windows by dragging, and programs that give their windows a shape of their own.
- `SmoothBoldFont`, `SmoothFont` given as a fontconfig pattern on Tiny Core, `SmoothFont` without `FlatStyle`, and text in scripts other than Latin.
- qvwm's workspace pager in flat mode. `qvwm-setup.sh` turns the pager off.
- Use over a longer time. The Tiny Core packager of the original extension notes that qvwm may not be stable everywhere; that applies here too.

One thing to know when building elsewhere: Tiny Core keeps the program loader in `/lib`, Ubuntu in `/lib64`. The build script links the program for Tiny Core's path. A program built without that setting does not start on Tiny Core and the shell only says "not found".

## Licence

qvwm is free software under the GNU General Public License, version 2 or later; see [COPYING](COPYING). The patch is a change to qvwm and is under the same licence, and so are the themes and the build script in this repository.

qvwm is Copyright (C) 1995-2002 Kenichi Kourai, with portions Copyright (C) 2006 Ivan Kurmanov and (C) 2020 Andrew Sveikauskas. This project is not affiliated with them, with the Tiny Core Linux project or with Microsoft. The themes use their own colours and drawings and contain no artwork from Windows.

The font Selawik is Copyright 2015 Microsoft Corporation and is licensed under the SIL Open Font License, version 1.1. It is not part of this repository. The extension contains the font files unchanged together with the licence text, in `/usr/local/share/qvwm/fonts`.

The patch, the themes and the build script were written with Claude (Anthropic) in December 2026.
