# Floating Panel for Cinnamon

Give any Cinnamon panel a small gap from the screen edge, rounded corners and a shadow. Right-click a panel to switch **Floating panel** on or off. Each panel remembers its own setting, and the panel keeps its existing theme, applets and layout.

## Screenshots

The same wallpaper is shown with Gruvbox Light and Gruvbox Dark Medium.

### Light

![Cinnamon desktop with a floating light panel and its Floating panel switch enabled](screenshots/light.png)

### Dark

![Cinnamon desktop with a floating dark panel and its Floating panel switch enabled](screenshots/dark.png)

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

The shown panel sits 8 logical pixels from its screen edge with a 12-pixel base inset at each end. Horizontal panels make extra room for adjacent side panels. The extension applies the effect to top, bottom, left and right panels.

An always-visible floating panel reserves space for its full height or width and the edge gap, so maximised windows fit alongside it. Auto-hide panels continue to reveal from the original screen edge. The saved choice follows the panel ID, so recreating a panel with a different ID gives it a separate choice.

## Update or uninstall

To update, extract the latest ZIP and run `sh install.sh` again, or pull the latest changes if you installed from Git. The installer keeps a previous copy when replacing a different installation and prints its location. Disable and re-enable the extension to reload it, or log out and back in. The floating choices are stored separately in Cinnamon’s settings.

If you installed a version with an earlier UUID, disable its entry first. To keep your panel choices, copy its settings JSON from the previous UUID’s Cinnamon spices directory to `cinnamon/spices/floating-panel/floating-panel.json` in your user config directory before enabling the new entry. You can also reselect your floating panels with the panel-menu switch.

To uninstall, disable **Floating Panel** in Extensions, then remove the `floating-panel` directory from your Cinnamon extensions directory. Disabling restores the normal panel positions and removes the panel-menu switches. If you also want to reset the saved choices, remove only `cinnamon/spices/floating-panel/floating-panel.json` from your user config directory, usually `~/.config`.

## Troubleshooting

- **The switch is missing.** Confirm the extension is enabled and right-click the panel itself. An applet can show its own context menu.
- **The extension is missing or disabled.** Check the installation directory and your Cinnamon version with `cinnamon --version`. The extension declares compatibility with 6.6.
- **The floating panel looks different in another theme.** The active Cinnamon theme still supplies the panel colours and applet styling. Try a theme with a visible panel background if the rounded edge is hard to see.
- **Reporting a problem.** Include your Cinnamon version, whether you use X11 or Wayland, the panel edge, its auto-hide setting, and the actions needed to reproduce the issue. Cinnamon’s Looking Glass can show extension errors.

## Licence

Copyright © 2026 kingbonj and contributors. The extension and installer are licensed under the [GNU General Public License, version 3 or later](LICENSE) (`GPL-3.0-or-later`).
