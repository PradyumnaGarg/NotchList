#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."

VERSION="$(cat VERSION)"
UNIVERSAL=1 ./build.sh

STAGE="$(mktemp -d)/NotchList"
mkdir -p "$STAGE"
ditto dist/NotchList.app "$STAGE/NotchList.app"
ln -s /Applications "$STAGE/Applications"
cat > "$STAGE/Read Me First.txt" <<'EOF'
Installing NotchList
====================

1. Drag NotchList onto the Applications folder in this window.
2. Open NotchList from your Applications folder.

The first time you open it, macOS may say it can't verify the developer,
because NotchList is a free open-source app that isn't notarized by Apple.
To open it anyway:

  System Settings > Privacy & Security > scroll down > "Open Anyway" next to NotchList

NotchList has no Dock or menu bar icon. Move the pointer to the notch and
click, or press Control-Option-N. To start it automatically or to quit, use
the ... menu at the bottom of the panel.

Source code: https://github.com/PradyumnaGarg/NotchList
EOF

OUT="dist/NotchList.dmg"
rm -f "$OUT"
hdiutil create -volname "NotchList $VERSION" -srcfolder "$STAGE" -fs HFS+ -format UDZO -imagekey zlib-level=9 -ov "$OUT" >/dev/null
rm -rf "$(dirname "$STAGE")"
echo "Packaged $OUT ($(du -h "$OUT" | cut -f1))"
