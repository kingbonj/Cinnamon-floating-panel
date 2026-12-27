#!/bin/sh
# SPDX-License-Identifier: GPL-3.0-or-later
set -eu

project=$(cd -- "$(dirname -- "$0")/.." && pwd)
scratch=$(mktemp -d)
trap 'rm -r -- "$scratch"' EXIT
export HOME="$scratch/home" XDG_CONFIG_HOME="$scratch/config" XDG_DATA_HOME="$scratch/user data"
data="$XDG_DATA_HOME/cinnamon"
target="$data/extensions/floating-panel"
settings="$XDG_CONFIG_HOME/cinnamon/spices/floating-panel/floating-panel.json"
mkdir -p "$HOME" "$(dirname -- "$settings")" "$scratch/runtime"
printf '%s\n' '{"floating-panels":{"value":[1,3]}}' > "$settings"
cp "$settings" "$scratch/original-settings"
for file in extension.js metadata.json settings-schema.json stylesheet.css icon.png; do
    cp "$project/floating-panel/$file" "$scratch/runtime/"
done

# Both entry points must install just the runtime and leave an identical copy alone.
sh "$project/install.sh"
diff -r "$scratch/runtime" "$target"
"$project/install.sh"
test -z "$(find "$data" -name '.floating-panel.backup.*')"

# An existing standalone install lacks the icon. The upgrade must save it intact.
mv "$target/icon.png" "$scratch/old-test-icon.png"
cp -R "$target" "$scratch/previous"
"$project/install.sh"
diff -r "$scratch/runtime" "$target"
set -- "$data"/.floating-panel.backup.*/floating-panel
test "$#" -eq 1
diff -r "$scratch/previous" "$1"

# A partial release must fail before replacing the working copy.
cp "$project/install.sh" "$scratch/"
cp -R "$scratch/previous" "$scratch/floating-panel"
if sh "$scratch/install.sh" 2>"$scratch/error"; then
    echo 'Incomplete release unexpectedly installed' >&2
    exit 1
fi
grep -q 'icon.png' "$scratch/error"
diff -r "$scratch/runtime" "$target"
cmp "$settings" "$scratch/original-settings"

default="$HOME/.local/share/cinnamon/extensions/floating-panel"
test ! -e "$default"
sh "$project/install.sh" --link-settings
test -L "$default"
test "$target" -ef "$default"
sh "$project/install.sh" --link-settings
mv "$default" "$scratch/test-link"

custom="$XDG_DATA_HOME"
unset XDG_DATA_HOME
sh "$project/install.sh"
diff -r "$scratch/runtime" "$default"
if XDG_DATA_HOME="$custom" sh "$project/install.sh" --link-settings 2>"$scratch/error"; then exit 1; fi
grep -q 'already exists' "$scratch/error"
test ! -L "$default"
diff -r "$scratch/runtime" "$default"
echo 'Standalone installation checks passed.'
