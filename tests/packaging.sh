#!/bin/sh
# SPDX-License-Identifier: GPL-3.0-or-later
set -eu

project=$(cd -- "$(dirname -- "$0")/.." && pwd)
scratch=$(mktemp -d)
trap 'rm -r -- "$scratch"' EXIT
mkdir -p "$scratch/tools" "$scratch/screenshots"
cp "$project/tools/package-spice" "$scratch/tools/"
cp "$project/screenshots/dark.png" "$scratch/screenshots/"
cp -R "$project/floating-panel" "$project/spices" "$project/LICENSE" "$scratch/"

source_dir="$scratch/floating-panel"
spice="$scratch/dist/spices/floating-panel"
runtime="$spice/files/floating-panel"
build="$scratch/tools/package-spice"
touch "$source_dir/po/test.po" "$source_dir/po/test.mo" "$source_dir/debug.log"
"$build"
grep -Fq '](../screenshots/dark.png)' "$scratch/spices/README.md"
grep -Fq '](screenshot.png)' "$spice/README.md"
cmp "$scratch/screenshots/dark.png" "$spice/screenshot.png"
cmp "$scratch/LICENSE" "$runtime/LICENSE"
for file in extension.js settings-schema.json stylesheet.css icon.png po/floating-panel.pot po/test.po; do
    cmp "$source_dir/$file" "$runtime/$file"
done
test ! -e "$runtime/debug.log"
test ! -e "$runtime/po/test.mo"
grep -Fq '"url": "https://github.com/linuxmint/cinnamon-spices-extensions/issues"' "$runtime/metadata.json"
if grep -Eq 'kingbonj/cinnamon-floating-panel|install\.sh|releases/download' "$spice/README.md" "$runtime/metadata.json"; then
    echo 'External installation instructions found in submission' >&2
    exit 1
fi

# A repeat build should pick up changes and drop obsolete translations.
mv "$source_dir/po/test.po" "$scratch/removed.po"
printf '\n' >> "$source_dir/extension.js"
"$build"
cmp "$source_dir/extension.js" "$runtime/extension.js"
test ! -e "$runtime/po/test.po"

# A missing source and an edited output must both leave the previous copy intact.
mv "$source_dir/icon.png" "$scratch/icon.png"
if "$build" 2>"$scratch/error"; then exit 1; fi
grep -q 'icon.png' "$scratch/error"
cmp "$scratch/icon.png" "$runtime/icon.png"
mv "$scratch/icon.png" "$source_dir/"
printf 'Local edit\n' >> "$spice/README.md"
if "$build" 2>"$scratch/error"; then exit 1; fi
grep -q 'edited output' "$scratch/error"
grep -q 'Local edit' "$spice/README.md"
echo 'Spices packaging checks passed.'
