// SPDX-FileCopyrightText: 2026 kingbonj and contributors
// SPDX-License-Identifier: GPL-3.0-or-later

'use strict';

const { Clutter, GLib } = imports.gi;
const Main = imports.ui.main;
const { PanelLoc } = imports.ui.panel;
const { PopupSwitchMenuItem } = imports.ui.popupMenu;
const { ExtensionSettings } = imports.ui.settings;

const STYLE_CLASS = 'volmar-floating-panel';
const FLOATING_PANELS = 'floating-panels';
const EDGE_GAP = 8;
const END_GAP = 12;
const FLOATING_STYLE = 'border-radius: 11px; box-shadow: 0 3px 9px rgba(0, 0, 0, 0.23);';

let metadata;
let controller;

class PanelControl {
    constructor(panel, owner) {
        this.panel = panel;
        this.actor = panel.actor;
        this.owner = owner;
        this.menu = null;
        this.menuItem = null;
        this.floating = false;
        this.reservation = null;
        this.style = null;
        this.actorSignals = [
            this.actor.connect('notify::allocation', () => {
                this.position();
                if (this.floating && this.panel.monitor)
                    this.updateReservation();
            }),
            this.actor.connect('notify::x', () => this.position()),
            this.actor.connect('notify::y', () => this.position()),
            this.actor.connect('destroy', () => {
                this.releaseReservation();
                this.owner.controls.delete(this.panel);
            }),
        ];
    }

    refresh(enabled) {
        const menu = this.panel._context_menu;
        if (menu !== this.menu) {
            this.menuItem?.destroy();
            this.menu = menu;
            this.menuItem = new PopupSwitchMenuItem('Floating panel', enabled);
            this.menuItem.connect('destroy', () => { this.menuItem = null; });
            this.menuItem.connect('toggled', (_item, state) => {
                menu.close(false);
                this.owner.toggle(this.panel.panelId, state);
            });
            menu.addMenuItem(this.menuItem, 4);
        }
        this.menuItem.setToggleState(enabled);

        if (enabled) {
            if (!this.floating) {
                this.originalStyle = this.actor.get_style();
                this.originalX = this.actor.translation_x;
                this.originalY = this.actor.translation_y;
                this.floating = true;
                this.actor.add_style_class_name(STYLE_CLASS);
            }
            this.setMargins();
            this.position();
            this.updateReservation();
        } else if (this.floating) {
            this.restorePanel();
        }
    }

    setMargins() {
        let margins;
        if (this.panel.is_vertical) {
            margins = `margin-top: ${END_GAP}px; margin-bottom: ${END_GAP}px;`;
        } else {
            // The side panels occupy these corners even when the top or bottom
            // panel leaves a gap to the edge of the screen.
            const inset = side => {
                const neighbour = Main.panelManager.getPanel(this.panel.monitorIndex, side);
                return END_GAP + (neighbour ? Math.ceil(neighbour.actor.width / global.ui_scale) + EDGE_GAP : 0);
            };
            margins = `margin-left: ${inset(PanelLoc.left)}px; margin-right: ${inset(PanelLoc.right)}px;`;
        }
        // Set the geometry and corners together so they apply even before
        // Cinnamon has loaded the extension stylesheet into the current theme.
        const style = `${margins} ${FLOATING_STYLE}`;
        if (this.style !== style) {
            this.style = style;
            const original = this.originalStyle?.trim();
            this.actor.set_style(original ? `${original.replace(/;$/, '')}; ${style}` : style);
        }
    }

    position() {
        if (!this.floating || !this.panel.monitor || this.panel._destroyed)
            return;

        const { actor, panel } = this;
        const { monitor, panelPosition: side, is_vertical: vertical } = panel;
        const leading = side === PanelLoc.top || side === PanelLoc.left;
        const coordinate = vertical ? actor.x : actor.y;
        const thickness = vertical ? actor.width : actor.height;
        const edge = vertical ? monitor.x : monitor.y;
        const span = vertical ? monitor.width : monitor.height;
        const exposed = leading ? coordinate + thickness - edge : edge + span - coordinate;
        // Follow Cinnamon's slide, leaving its one-pixel reveal strip on the
        // screen edge when fully hidden.
        const fraction = Math.max(0, Math.min(1, (exposed - 1) / Math.max(1, thickness - 1)));
        const offset = Math.round(EDGE_GAP * global.ui_scale * fraction) * (leading ? 1 : -1);
        const x = this.originalX + (vertical ? offset : 0);
        const y = this.originalY + (vertical ? 0 : offset);
        if (actor.translation_x !== x || actor.translation_y !== y) {
            actor.set_translation(x, y, actor.translation_z);
            Main.layoutManager.updateChrome();
        }
    }

    updateReservation() {
        if (this.panel.isHideable()) {
            this.releaseReservation();
            return;
        }
        const { monitor, panelPosition: side, is_vertical: vertical } = this.panel;
        const thickness = (vertical ? this.actor.width : this.actor.height) + EDGE_GAP * global.ui_scale;
        const x = side === PanelLoc.right ? monitor.x + monitor.width - thickness : monitor.x;
        const y = side === PanelLoc.bottom ? monitor.y + monitor.height - thickness : monitor.y;
        if (!this.reservation) {
            this.reservation = new Clutter.Actor({ name: 'volmar-floating-panel-strut', reactive: false });
            // A translated panel no longer touches the edge. Reserve the
            // footprint there independently of the panel's click region.
            Main.layoutManager.addChrome(this.reservation, { affectsStruts: true, affectsInputRegion: false });
        }
        this.reservation.set_position(x, y);
        this.reservation.set_size(vertical ? thickness : monitor.width, vertical ? monitor.height : thickness);
    }

    releaseReservation() {
        if (this.reservation) {
            Main.layoutManager.removeChrome(this.reservation);
            this.reservation.destroy();
            this.reservation = null;
        }
    }

    restorePanel() {
        this.floating = false;
        this.style = null;
        this.actor.remove_style_class_name(STYLE_CLASS);
        this.actor.set_style(this.originalStyle);
        this.actor.set_translation(this.originalX, this.originalY, this.actor.translation_z);
        this.releaseReservation();
        Main.layoutManager.updateChrome();
    }

    destroy() {
        for (const signal of this.actorSignals)
            this.actor.disconnect(signal);
        if (this.floating && !this.panel._destroyed)
            this.restorePanel();
        else
            this.releaseReservation();
        this.menuItem?.destroy();
    }
}

class FloatingPanelExtension {
    constructor(uuid) {
        this.controls = new Map();
        this.idle = 0;
        this.settings = new ExtensionSettings(this, uuid);
        this.settings.bind(FLOATING_PANELS, 'floatingPanels', () => this.queueRefresh());
        this.signals = [
            ...['panels-enabled', 'panels-autohide', 'panels-height'].map(key =>
                [global.settings, global.settings.connect(`changed::${key}`, () => this.queueRefresh())]),
            [Main.layoutManager, Main.layoutManager.connect('monitors-changed', () => this.queueRefresh())],
            [Main.themeManager, Main.themeManager.connect('theme-set', () => this.queueRefresh())],
        ];
        this.refresh();
    }

    queueRefresh() {
        if (!this.idle) {
            this.idle = GLib.idle_add(GLib.PRIORITY_DEFAULT_IDLE, () => {
                this.idle = 0;
                this.refresh();
                return GLib.SOURCE_REMOVE;
            });
        }
    }

    refresh() {
        const panels = new Set(Main.panelManager.getPanels().filter(panel => panel && !panel._destroyed));
        for (const [panel, control] of this.controls) {
            if (!panels.has(panel)) {
                control.destroy();
                this.controls.delete(panel);
            }
        }

        for (const panel of panels) {
            if (!this.controls.has(panel))
                this.controls.set(panel, new PanelControl(panel, this));
            this.controls.get(panel).refresh(this.floatingPanels.includes(panel.panelId));
        }
    }

    toggle(id, floating) {
        const selected = new Set(this.floatingPanels);
        if (floating)
            selected.add(id);
        else
            selected.delete(id);
        this.floatingPanels = [...selected];
        this.queueRefresh();
    }

    destroy() {
        if (this.idle)
            GLib.source_remove(this.idle);
        for (const [object, signal] of this.signals)
            object.disconnect(signal);
        for (const control of this.controls.values())
            control.destroy();
        this.controls.clear();
        this.settings.finalize();
    }
}

function init(meta) {
    metadata = meta;
}

function enable() {
    controller = new FloatingPanelExtension(metadata.uuid);
}

function disable() {
    controller?.destroy();
    controller = null;
}
