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

- Cinnamon 6.6 or later. The current build was tested on Cinnamon 6.8.7 under Wayland and X11. An earlier version was tested on Cinnamon 6.6.9.
- Install it as your desktop user. The extension runs inside Cinnamon and uses Cinnamon’s own panel and settings APIs.

## Installation

Download [floating-panel.zip](https://github.com/kingbonj/cinnamon-floating-panel/releases/latest/download/floating-panel.zip), extract it, and run `sh install.sh` from the extracted folder. The archive includes [installation instructions](INSTALL.md).

To install from Git, run these commands in a terminal.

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

On a floating bottom panel, Start, Calendar and other standard applet menus open above the panel. The outer buttons follow the panel’s rounded corners when highlighted. Themes such as Meadow can use `-floating-start-cap-radius` to style the inner corners of the Start button.

An always-visible floating panel reserves space for its height or width and the gaps on both sides, so maximised windows leave room beside it. Auto-hide panels continue to reveal from the original screen edge. The saved choice follows the panel ID, so recreating a panel with a different ID gives it a separate choice.

## Appearance settings

Right-click an empty part of a panel and select **Floating Panel Settings**. You can also use the settings button under **System Settings → Extensions → Floating Panel**. Appearance changes apply immediately to all floating panels.

- **Screen padding.** All four sides start at 8 logical pixels. With equal padding enabled, one value controls every side. Turn it off to set the top, bottom, left and right independently, from 0 to 64 px. On a bottom panel, bottom padding sets the gap below it, top padding sets the gap above it for maximised windows, and left and right padding inset its ends. For panels on other edges, the side facing the centre of the screen sets the window gap. Switching between linked and individual padding preserves both sets of values.
- **Corner radius.** Each end starts at 11 px. Adjust the left and right sides separately from 0 to 48 px. Zero makes that side square. Cinnamon limits the visible curve to the panel’s dimensions.
- **Panel background.** The theme supplies the default transparency. Turn off **Use theme transparency** to reveal the slider. At 0% the background is opaque, and at 100% it is clear. Applets and text keep their opacity. Floating panels replace border images with a rounded colour or gradient fill. If the image supplies the entire background, as in Breeze, the extension takes the colour and opacity from its centre.

## Update or uninstall

To update, extract the latest ZIP or pull the latest changes in your Git checkout, then run `sh install.sh` again. The installer keeps a previous copy when replacing a different installation and prints its location. Disable and re-enable the extension to reload it, or log out and back in. Cinnamon keeps the saved floating-panel choices and adds defaults for new appearance settings.

If you installed a version with an earlier UUID, disable its entry first. To keep your panel choices, copy its settings JSON from the previous UUID’s Cinnamon spices directory to `cinnamon/spices/floating-panel/floating-panel.json` in your user config directory before enabling the new entry. You can also reselect your floating panels with the panel-menu switch.

To uninstall, disable **Floating Panel** in Extensions, then remove the `floating-panel` directory from your Cinnamon extensions directory. If you used `--link-settings`, also remove the link it created. Disabling restores the normal panel positions and removes the panel-menu switches. If you also want to reset the saved choices, remove only `cinnamon/spices/floating-panel/floating-panel.json` from your user config directory, usually `~/.config`.

## Troubleshooting

- **The switch is missing.** Confirm the extension is enabled and right-click the panel itself. An applet can show its own context menu.
- **The extension is missing or disabled.** Check the installation directory and your Cinnamon version with `cinnamon --version`.
- **Settings will not open with a custom data directory.** Some versions of `xlet-settings` only look in the default location. Run `sh install.sh --link-settings` to link `~/.local/share/cinnamon/extensions/floating-panel` to your custom installation. An unrelated copy or link there will be left alone.
- **Looking Glass reports a missing setting.** Disable the extension and move `floating-panel.json` from its configuration directory to a safe backup location. Enable the extension to let Cinnamon create fresh defaults, or restore a known good backup before enabling it.
- **The floating panel looks different in another theme.** The active Cinnamon theme still supplies the panel colours and applet styling. Try a theme with a visible panel background if the rounded edge is hard to see.
- **Reporting a problem.** Include your Cinnamon version, whether you use X11 or Wayland, the panel edge, its auto-hide setting, and the actions needed to reproduce the issue. Cinnamon’s Looking Glass can show extension errors.

## Building the Cinnamon Spices submission

Run `./tools/package-spice` with Python 3. It assembles the submission from the same runtime files, the monitor icon, the dark screenshot, [Spices documentation](spices/README.md) and translation sources. Both installations use the UUID `floating-panel` and share the same saved choices. Install one copy at a time.

Copy only `dist/spices/floating-panel/` into the root of a [Cinnamon Spices extensions checkout](https://github.com/linuxmint/cinnamon-spices-extensions). Run `./validate-spice floating-panel` there. Keep the pull request limited to that directory and prefix its title and commit subjects with `Floating Panel: `. Edit source files here and rebuild. The packager stops if it detects local edits in the output.

After changing user-facing strings, run `./cinnamon-spices-makepot floating-panel` in the Spices checkout and copy the updated template from `floating-panel/files/floating-panel/po/` back into `floating-panel/po/`. Keep translation sources there as `.po` files.

### Regression checks

- Run `./tests/standalone.sh` and `./tests/packaging.sh` to check installation, upgrades, backups and packaging in temporary directories.
- After building, run `./tests/cinnamon.sh`, `./tests/cinnamon.sh spices` and `./tests/cinnamon.sh xdg`. Each starts an isolated X11 Cinnamon session with a temporary profile. These checks require Cinnamon, Xvfb, xauth, D-Bus, xmessage and Python 3 with GTK 3 introspection.
- Run `./tests/cinnamon.sh wayland` with the same dependencies to check theme changes, image-backed backgrounds, button corners and menu placement in a nested Cinnamon Wayland session.

## Licence

Copyright © 2026 kingbonj and contributors. The extension and installer are licensed under the [GNU General Public License, version 3 or later](LICENSE) (`GPL-3.0-or-later`).
