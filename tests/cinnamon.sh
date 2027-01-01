#!/bin/sh
# SPDX-License-Identifier: GPL-3.0-or-later
# Run only in a disposable display, home, settings store and session bus.
set -eu
project=$(cd -- "$(dirname -- "$0")/.." && pwd)
profile=$(mktemp -d)
trap 'rm -r -- "$profile"' EXIT
export HOME="$profile" XDG_DATA_HOME="$profile/.local/share" XDG_CONFIG_HOME="$profile/.config"
extensions="$XDG_DATA_HOME/cinnamon/extensions"
session=x11
case "${1:-standalone}" in
    standalone) sh "$project/install.sh" ;;
    wayland)
        session=wayland
        sh "$project/install.sh"
        ;;
    xdg)
        export XDG_DATA_HOME="$profile/custom data"
        sh "$project/install.sh" --link-settings
        ;;
    spices)
        mkdir -p "$extensions"
        cp -R "$project/dist/spices/floating-panel/files/floating-panel" "$extensions/"
        ;;
    *) echo 'Usage: tests/cinnamon.sh [standalone|wayland|xdg|spices]' >&2; exit 2 ;;
esac

cd "$profile"
mkdir -m 700 run
env -i HOME="$HOME" XDG_DATA_HOME="$XDG_DATA_HOME" PATH="$PATH" LANG=C.UTF-8 TMPDIR="$profile" XDG_SESSION_TYPE="$session" XDG_CURRENT_DESKTOP=X-Cinnamon \
    XDG_RUNTIME_DIR="$profile/run" GSETTINGS_BACKEND=keyfile LIBGL_ALWAYS_SOFTWARE=1 \
    GIO_USE_VFS=local NO_AT_BRIDGE=1 xvfb-run -a -s "-screen 0 1440x900x24" \
    dbus-run-session -- python3 - <<'PY'
import json
import os
from pathlib import Path
import subprocess
import time

import gi
gi.require_version('Gdk', '3.0')
from gi.repository import Gdk, Gio, GLib

uuid = 'floating-panel'
wayland = os.environ['XDG_SESSION_TYPE'] == 'wayland'
panel = 'imports.ui.main.panel'
items = f'{panel}._context_menu._getMenuItems()'
toggle = f'{items}.find(i => i.label?.text === "Floating panel")'
running = 'imports.ui.extensionSystem.runningExtensions.includes("floating-panel")'
work_height = 'global.workspace_manager.get_active_workspace().get_work_area_for_monitor(0).height'
screen = Gdk.Screen.get_default()
pointer = Gdk.Display.get_default().get_default_seat().get_pointer()
bus = Gio.bus_get_sync(Gio.BusType.SESSION, None)


def evaluate(code):
    ok, result = bus.call_sync('org.Cinnamon', '/org/Cinnamon', 'org.Cinnamon', 'Eval',
                               GLib.Variant('(s)', (code,)), None,
                               Gio.DBusCallFlags.NONE, 3000, None).unpack()
    if not ok:
        raise RuntimeError(f'{code} failed: {result}')
    return json.loads(result) if result else None


def expect(code, expected=True, seconds=3):
    end = time.monotonic() + seconds
    while True:
        try:
            result = evaluate(code)
        except GLib.Error as error:
            # Cinnamon owns the bus name before exporting its object.
            if code != running or not error.matches(Gio.dbus_error_quark(), Gio.DBusError.UNKNOWN_METHOD):
                raise
            result = None
        if result == expected:
            return
        if time.monotonic() >= end:
            raise AssertionError(f'{code}: expected {expected}, got {result}')
        time.sleep(0.05)


def move(x, y):
    pointer.warp(screen, x, y)
    screen.get_display().sync()
    time.sleep(0.4)  # allow the slide and Cinnamon's delayed leave check to finish


def change(key, *values):
    expect(f'global.settings.set_strv("{key}", {json.dumps(values)})')


def check_themes():
    # A contrasting frame catches sampling the SVG edges instead of the fill.
    themes = Path(os.environ['XDG_DATA_HOME']) / 'themes'
    for name, fill in [('Day', '#eff0f1'), ('Night', '#202326')]:
        directory = themes / name / 'cinnamon'
        directory.mkdir(parents=True)
        (directory / 'panel.svg').write_text(
            '<svg xmlns="http://www.w3.org/2000/svg" width="24" height="24">'
            '<rect width="24" height="24" fill="none" stroke="red" stroke-width="4"/>'
            f'<rect x="2" y="2" width="20" height="20" fill="{fill}" opacity=".85"/></svg>')
        (directory / 'cinnamon.css').write_text(
            '.panel-bottom { background-color: transparent; border-image: url("panel.svg") 6 6 6 6; }')

    def theme(name):
        evaluate(f'imports.ui.main.themeManager._settings.set_string("name", "{name}")')

    def setting(key, value):
        bus.call_sync('org.Cinnamon', '/org/Cinnamon', 'org.Cinnamon', 'updateSetting',
                      GLib.Variant('(ssss)', (uuid, uuid, key, json.dumps(value))),
                      None, Gio.DBusCallFlags.NONE, 3000, None)

    expect(running, seconds=12)
    expect('imports.gi.Meta.is_wayland_compositor()')
    expect(f'{toggle}.state', False)
    evaluate(f'{toggle}.toggle()')
    change('panels-height', '1:44')
    setting('padding', 10)
    node = f'{panel}.actor.get_theme_node()'
    colour = f'{node}.get_background_color().to_string()'
    theme('Day')
    expect(colour, '#eff0f1d9')
    setting('radius-left', 12)
    setting('radius-right', 16)
    expect(f'{node}.get_border_radius(0)', 12)
    expect(f'{node}.get_border_radius(1)', 16)
    expect(colour, '#eff0f1d9')
    expect(f'{panel}.actor.x', 10)
    expect(f'{panel}.actor.translation_y', -10)
    expect(f'global.stage.height - {work_height}', 64)
    setting('transparency', 70)
    setting('use-theme-transparency', False)
    expect(f'["#eff0f14c", "#eff0f14d"].includes({colour})')
    theme('Night')
    expect(f'["#2023264c", "#2023264d"].includes({colour})')
    setting('use-theme-transparency', True)
    expect(colour, '#202326d9')
    theme('Day')
    expect(colour, '#eff0f1d9')
    print('Theme changes, image colours, radii, padding and transparency passed.')

    for name, corner, radius in [('menu', 0, 12), ('calendar', 1, 16)]:
        applet = f'imports.ui.appletManager.getRunningInstancesForUuid("{name}@cinnamon.org")[0]'
        popup = f'{applet}.menu.actor'
        expect(f'{applet}.actor.get_theme_node().get_border_radius({corner})', radius)
        evaluate(f'{applet}.menu.open(false)')
        expect(f'{popup}.visible')
        if name == 'menu':
            for selection in ['Night', 'Day', 'Night']:
                theme(selection)
            expect(colour, '#202326d9')
            expect(f'{popup}.visible')
        expect(f'{popup}.translation_y', -10)
        expect(f'Math.round({popup}.get_transformed_position()[1] + {popup}.height) === '
               f'Math.round({panel}.actor.get_transformed_position()[1])')
        evaluate(f'{applet}.menu.close(false)')
    change('enabled-extensions')
    expect(running, False)
    expect(f'!!{node}.get_border_image()')
    expect(f'{popup}.translation_y', 0)
    expect(f'{applet}.actor.get_theme_node().get_border_radius(1)', 0)
    expect(f'{panel}.actor.translation_y', 0)
    print('Wayland menu placement, edge button corners and clean disable passed.')


def check():
    expect(running, seconds=10)
    expect(f'{toggle}.state', False)
    expect(f'{items}.some(i => i.label?.text === "Floating Panel Settings")')
    expect(work_height, 860)
    evaluate(f'{toggle}.toggle()')
    expect(work_height, 844)
    expect(f'{panel}.actor.translation_y', -8)
    change('enabled-extensions')
    expect(running, False)
    expect(work_height, 860)
    expect(f'{panel}.actor.translation_y', 0)
    expect(f'{items}.some(i => i.label?.text?.startsWith("Floating"))', False)
    change('enabled-extensions', uuid)
    expect(running)
    expect(f'{toggle}.state')
    expect(work_height, 844)
    print('Toggle, work area, clean disable and saved selection passed.')

    evaluate(f'{items}.find(i => i.label?.text === "Floating Panel Settings").activate()')
    settings_window = 'global.get_window_actors().find(a => a.meta_window.get_title() === "Floating Panel")'
    expect(f'Boolean({settings_window})', seconds=6)
    evaluate(f'{settings_window}.meta_window.delete(global.get_current_time())')
    expect(f'Boolean({settings_window})', False)
    print('Extension settings opened from the panel menu.')

    # Each route runs from the reveal pixel to the inner panel edge, back
    # into the click-through gap, then around the end without crossing it.
    change('panels-autohide', '1:true')
    for edge, near, reveal, inside, gap, outside in [
        ('bottom', (650, 898), (650, 899), (650, 855), (650, 896), (2, 896)),
        ('left', (1, 450), (0, 450), (45, 450), (3, 450), (3, 2)),
        ('top', (650, 1), (650, 0), (650, 45), (650, 3), (2, 3)),
        ('right', (1438, 450), (1439, 450), (1395, 450), (1436, 450), (1436, 2)),
    ]:
        move(720, 450)
        change('panels-enabled', f'1:0:{edge}')
        expect(f'{panel}.panelPosition === imports.ui.panel.PanelLoc.{edge}')
        expect(f'{panel}._hidden')
        time.sleep(0.35)
        # A wider input region would steal clicks just inside the edge.
        move(*near)
        expect(f'{panel}._hidden')
        move(*reveal)
        expect(f'{panel}._hidden', False)
        move(*inside)
        expect(f'{panel}._mouseOnPanel()')
        move(*gap)
        expect(f'{panel}._hidden', False)
        move(*outside)
        expect(f'{panel}._hidden')
        print(f'{edge.capitalize()} panel reveal and gap exit passed.')

    move(720, 450)
    change('panels-enabled', '1:0:bottom')
    change('panels-autohide', '1:intel')
    expect(f'{panel}._hidden', False)
    # The panel begins at y=852, eight pixels before the native panel.
    # A window overlapping only those eight pixels must trigger hiding.
    window = subprocess.Popen(['xmessage', '-geometry', '350x150+200+250', 'Overlap test'])
    try:
        expect('global.display.focus_window?.get_title() === "xmessage"')
        for bottom, hidden in [(852, False), (856, True), (852, False)]:
            evaluate('(() => {const w = global.display.focus_window;'
                     f'w.move_frame(true, 180, {bottom} - w.get_frame_rect().height);}})()')
            time.sleep(0.4)
            expect(f'{panel}._hidden', hidden)
        print('Intelligent hide at the floating panel boundary passed.')
    finally:
        window.terminate()
        window.wait(timeout=3)

    change('panels-autohide', '1:false')
    expect(work_height, 844)
    expect(f'Object.hasOwn({panel}, "_mouseOnPanel")', False)
    expect(f'Object.hasOwn({panel}, "_queueShowHidePanel")', False)
    change('panels-enabled', '1:0:bottom', '2:0:left')
    side = 'imports.ui.main.panelManager.getPanels().find(p => p?.panelId === 2)'
    side_toggle = toggle.replace(panel, side)
    expect(f'{side}?.actor.get_width()', 40)
    expect(f'{side_toggle}?.state', False)
    expect(f'{panel}.actor.x', 48)
    evaluate(f'{side_toggle}.toggle()')
    expect(f'{panel}.actor.x', 56)
    expect(f'{side}.actor.translation_x', 8)
    change('panels-enabled', '1:0:bottom')
    expect(f'{panel}.actor.x', 8)
    print('Independent panel choices, adjacent spacing and removal passed.')

    change('enabled-extensions')
    expect(work_height, 860)
    # Simulate a damaged settings file only in this disposable profile.
    config = Path.home() / '.config/cinnamon/spices/floating-panel/floating-panel.json'
    original = config.read_bytes()
    data = json.loads(original)
    del data['floating-panels']
    config.write_text(json.dumps(data))
    change('enabled-extensions', uuid)
    time.sleep(0.6)
    expect(running, False)
    change('enabled-extensions')
    expect('Boolean(imports.ui.main.settingsManager.uuids["floating-panel"]?.["floating-panel"])', False)
    change('panels-height', '1:55')
    expect(work_height, 845)
    config.write_bytes(original)
    change('enabled-extensions', uuid)
    expect(running)
    expect(work_height, 829)
    expect(f'{toggle}.state')
    print('Failed startup cleanup and recovery with restored settings passed.')


def check_log():
    log = Path('session.log').read_text()
    for warning in ['panel.height should no longer be accessed', 'JS ERROR:', 'Gjs-CRITICAL']:
        if warning in log:
            raise AssertionError(warning)


settings = Gio.Settings.new('org.cinnamon')
applets = ['panel1:left:0:menu@cinnamon.org:0']
if wayland:
    applets.append('panel1:right:0:calendar@cinnamon.org:1')
settings.set_strv('enabled-applets', applets)
settings.set_strv('enabled-extensions', [uuid])
Gio.Settings.sync()
with open('session.log', 'w') as output:
    options = ['--wayland', '--nested'] if wayland else ['--x11']
    desktop = subprocess.Popen(['cinnamon', *options, '--sm-disable'],
                               stdout=output, stderr=subprocess.STDOUT)
    try:
        subprocess.run(['gdbus', 'wait', '--session', '--timeout', '12', 'org.Cinnamon'], check=True)
        if wayland:
            check_themes()
        else:
            check()
        check_log()
    except Exception:
        print(Path('session.log').read_text()[-3500:])
        raise
    finally:
        desktop.terminate()
        desktop.wait(timeout=5)
PY
