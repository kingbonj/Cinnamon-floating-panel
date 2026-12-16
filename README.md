# Floating Panel for Cinnamon

Give any Cinnamon panel a gap from the screen edge, adjustable corners and a shadow. Right-click a panel to switch **Floating panel** on or off. Each panel remembers its own setting, and floating panels share the appearance controls.

## Screenshots

The same wallpaper and custom appearance settings are shown with Gruvbox Light and Gruvbox Dark Medium.

### Light

![Cinnamon desktop with a floating light panel and its Floating Panel Settings menu entry](screenshots/light.png)

### Dark

![Cinnamon desktop with a floating dark panel and its Floating Panel Settings menu entry](screenshots/dark.png)

### Appearance settings

![Floating Panel settings with separate screen padding values, left and right corner radii, and a background transparency slider](screenshots/settings.png)

## Requirements

- Cinnamon 6.6. The extension was tested on Cinnamon 6.6.9 in an X11 session.
- Install it as your desktop user. The extension runs inside Cinnamon and uses Cinnamon’s own panel and settings APIs.

## Installation

Download [floating-panel.zip](https://github.com/kingbonj/cinnamon-floating-panel/releases/latest/download/floating-panel.zip), extract it, and run `sh install.sh` from the extracted folder. The archive includes [installation instructions](INSTALL.md).

To install from Git instead, run:

```sh
git clone https://github.com/kingbonj/cinnamon-floating-panel.git
cd cinnamon-floating-panel
./install.sh
```

Open **System Settings → Extensions**, select **Floating Panel** and enable it. If Cinnamon has already opened the Extensions settings, close and reopen the window to refresh the list.

For a manual install, copy the entire `floating-panel` directory into `~/.local/share/cinnamon/extensions/`, or into `$XDG_DATA_HOME/cinnamon/extensions/` if you use a custom data directory. Keep the directory name intact so it matches the extension UUID.

## Usage

1. Right-click an empty part of the panel you want to change.
2. Turn on **Floating panel**. The menu closes and the panel moves in from the screen edge.
3. Repeat on any other panel you want to float. Turn the switch off to put that panel back against the edge.

The extension supports top, bottom, left and right panels. Horizontal panels make extra room for adjacent side panels.

On a floating bottom panel, the Cinnamon Start menu opens above the panel. Themes such as Meadow can use `-floating-start-cap-radius` on the Start button to join it to the panel’s rounded end.

An always-visible floating panel reserves space for its height or width and the gaps on both sides, so maximised windows leave room beside it. Auto-hide panels continue to reveal from the original screen edge. The saved choice follows the panel ID, so recreating a panel with a different ID gives it a separate choice.

## Appearance settings

Right-click an empty part of a panel and select **Floating Panel Settings**. You can also use the settings button under **System Settings → Extensions → Floating Panel**. Appearance changes apply immediately to all floating panels.

- **Screen padding.** All four sides start at 8 logical pixels. With equal padding enabled, one value controls every side. Turn it off to set the top, bottom, left and right independently, from 0 to 64 px. On a bottom panel, bottom padding sets the gap below it, top padding sets the gap above it for maximised windows, and left and right padding inset its ends. For panels on other edges, the side facing the centre of the screen sets the window gap. Switching between linked and individual padding preserves both sets of values.
- **Corner radius.** Each end starts at 11 px. Adjust the left and right sides separately from 0 to 48 px. Zero makes that side square. Cinnamon limits the visible curve to the panel’s dimensions.
- **Panel background.** The theme supplies the default transparency. Turn off **Use theme transparency** to reveal the slider. At 0% the background is opaque, and at 100% it is clear. Applets and text keep their opacity. An image-backed theme uses a colour or gradient fill under custom transparency. A border image also gives way to that fill when using a custom corner radius.

## Update or uninstall

To update, extract the latest ZIP and run `sh install.sh` again, or pull the latest changes if you installed from Git. The installer keeps a previous copy when replacing a different installation and prints its location. Disable and re-enable the extension to reload it, or log out and back in. Cinnamon keeps the saved floating-panel choices and adds defaults for new appearance settings.

If you installed a version with an earlier UUID, disable its entry first. To keep your panel choices, copy its settings JSON from the previous UUID’s Cinnamon spices directory to `cinnamon/spices/floating-panel/floating-panel.json` in your user config directory before enabling the new entry. You can also reselect your floating panels with the panel-menu switch.

To uninstall, disable **Floating Panel** in Extensions, then remove the `floating-panel` directory from your Cinnamon extensions directory. Disabling restores the normal panel positions and removes the panel-menu switches. If you also want to reset the saved choices, remove only `cinnamon/spices/floating-panel/floating-panel.json` from your user config directory, usually `~/.config`.

## Troubleshooting

- **The switch is missing.** Confirm the extension is enabled and right-click the panel itself. An applet can show its own context menu.
- **The extension is missing or disabled.** Check the installation directory and your Cinnamon version with `cinnamon --version`. The extension declares compatibility with 6.6.
- **The floating panel looks different in another theme.** The active Cinnamon theme still supplies the panel colours and applet styling. Try a theme with a visible panel background if the rounded edge is hard to see.
- **Reporting a problem.** Include your Cinnamon version, whether you use X11 or Wayland, the panel edge, its auto-hide setting, and the actions needed to reproduce the issue. Cinnamon’s Looking Glass can show extension errors.

## Licence

Copyright © 2026 kingbonj and contributors. The extension and installer are licensed under the [GNU General Public License, version 3 or later](LICENSE) (`GPL-3.0-or-later`).
