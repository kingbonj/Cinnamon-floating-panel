#!/bin/sh
# SPDX-License-Identifier: GPL-3.0-or-later
set -eu

uuid=volmar-floating-panel@volmar
files='extension.js metadata.json settings-schema.json stylesheet.css'

show_help() {
    printf '%s\n' 'Usage: ./install.sh' \
        'Installs Floating Panel for the current user. Enable it in Cinnamon System Settings → Extensions.'
}

case "${1:-}" in
    -h|--help) show_help; exit 0 ;;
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

same_files=true
for file in $files; do
    if [ ! -r "$uuid/$file" ]; then
        printf 'Missing extension file: %s\n' "$uuid/$file" >&2
        exit 1
    fi
    if ! cmp -s -- "$uuid/$file" "$target/$file"; then same_files=false; fi
done
if [ "$same_files" = true ]; then
    printf '%s\n' 'Floating Panel is already installed. Enable it in Cinnamon’s Extensions settings.'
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
printf '%s\n' 'Floating Panel installed. Enable it in Cinnamon’s Extensions settings.'
