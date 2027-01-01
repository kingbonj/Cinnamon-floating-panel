# Install Floating Panel

Floating Panel requires Cinnamon 6.6 or later. The current build was tested on Cinnamon 6.8.7 under Wayland and X11.

1. Extract `floating-panel.zip` and open the extracted folder containing `install.sh`.
2. Open a terminal in that folder and run `sh install.sh` as your desktop user.
3. In **System Settings → Extensions**, enable **Floating Panel**. Close and reopen the Extensions window if it was already open.
4. Right-click an empty part of a panel and turn on **Floating panel**. Each panel remembers its own setting.
5. Choose **Floating Panel Settings** from the same menu to adjust edge padding, the left and right corner radii, and background transparency. On an always-visible bottom panel, top padding controls the gap above it for maximised windows.

If you use a custom `XDG_DATA_HOME` and the settings window does not open, run `sh install.sh --link-settings`. This adds a link at `~/.local/share/cinnamon/extensions/floating-panel` for Cinnamon versions that look there. The installer leaves any separate installation there untouched.

To update, run the installer from the new archive, then disable and re-enable the extension. If upgrading from a build with an earlier extension ID, disable the earlier entry first. The [project guide](https://github.com/kingbonj/cinnamon-floating-panel#update-or-uninstall) explains how to carry over its settings and how to uninstall.

Floating Panel is licensed under the GNU General Public License, version 3 or later. See `LICENSE`.
