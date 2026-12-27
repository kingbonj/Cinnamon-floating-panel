#!/bin/sh
# SPDX-License-Identifier: GPL-3.0-or-later
set -eu

uuid=floating-panel
files='extension.js metadata.json settings-schema.json stylesheet.css icon.png'

show_help() {
    printf '%s\n' 'Usage: ./install.sh [--link-settings]' \
        'Installs Floating Panel for the current user. Enable it in Cinnamon System Settings → Extensions.' \
        'With a custom XDG_DATA_HOME, --link-settings also makes the extension visible to xlet-settings in ~/.local/share.'
}

link_settings=false
case "${1:-}" in
    -h|--help) show_help; exit 0 ;;
    --link-settings) link_settings=true; shift ;;
    '') ;;
    *) show_help >&2; exit 2 ;;
esac
[ "$#" -eq 0 ] || exit 2
if [ "$(id -u)" -eq 0 ]; then
    printf '%s\n' 'Run this installer as the desktop user, without sudo.' >&2
    exit 1
fi

cd -- "$(dirname -- "$0")"
cinnamon_data=${XDG_DATA_HOME:-"$HOME/.local/share"}/cinnamon
extensions_dir="$cinnamon_data/extensions"
target="$extensions_dir/$uuid"
settings_path="$HOME/.local/share/cinnamon/extensions/$uuid"

# Some versions of xlet-settings only search the default data directory.
# Create a compatibility link only on request, never replace a second copy.
if [ "$link_settings" = true ]; then
    case "$target" in
        /*) ;;
        *) printf '%s\n' 'XDG_DATA_HOME must be an absolute path.' >&2; exit 1 ;;
    esac
    if { [ -e "$settings_path" ] || [ -L "$settings_path" ]; } && [ ! "$settings_path" -ef "$target" ]; then
        printf 'An installation or link already exists at %s. Leaving it unchanged.\n' "$settings_path" >&2
        exit 1
    fi
fi

link_settings_directory() {
    if [ "$link_settings" = true ] && [ ! "$settings_path" -ef "$target" ]; then
        mkdir -p -- "$(dirname -- "$settings_path")"
        ln -sT -- "$target" "$settings_path"
        printf 'Created settings link at %s\n' "$settings_path"
    fi
}

same_files=true
for file in $files; do
    if [ ! -r "$uuid/$file" ]; then
        printf 'Missing extension file: %s\n' "$uuid/$file" >&2
        exit 1
    fi
    if ! cmp -s -- "$uuid/$file" "$target/$file"; then same_files=false; fi
done
if [ "$same_files" = true ]; then
    link_settings_directory
    printf '%s\n' 'Floating Panel is already installed. Enable it in System Settings → Extensions.'
    exit 0
fi

mkdir -p -- "$extensions_dir"
staged=$(mktemp -d "$extensions_dir/.$uuid.install.XXXXXX")
backup=
cleanup() {
    if [ -n "$backup" ] && [ ! -e "$target" ] && [ ! -L "$target" ]; then
        previous="$backup/$uuid"
        if [ -e "$previous" ] || [ -L "$previous" ]; then
            mv -T -- "$previous" "$target" || printf 'Previous installation available at %s\n' "$previous" >&2
        fi
    fi
    if [ -d "$staged" ]; then rm -r -- "$staged"; fi
}
trap cleanup EXIT
trap 'exit 1' HUP INT TERM
chmod 755 "$staged"
for file in $files; do
    install -m 644 -- "$uuid/$file" "$staged/"
done

if [ -e "$target" ] || [ -L "$target" ]; then
    backup=$(mktemp -d "$cinnamon_data/.$uuid.backup.XXXXXX")
    mv -T -- "$target" "$backup/$uuid"
fi
mv -T -- "$staged" "$target"

if [ -n "$backup" ]; then printf 'Previous installation saved to %s\n' "$backup"; fi
link_settings_directory
printf '%s\n' 'Floating Panel installed. Enable it in System Settings → Extensions.'
