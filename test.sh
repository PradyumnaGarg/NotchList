#!/bin/bash
# Swift Testing ships with the Command Line Tools but is not on the default search path without Xcode.
set -euo pipefail
cd "$(dirname "$0")"

CLT=/Library/Developer/CommandLineTools
FW="$CLT/Library/Developer/Frameworks"

swift test \
  -Xswiftc -F -Xswiftc "$FW" \
  -Xswiftc -plugin-path -Xswiftc "$CLT/usr/lib/swift/host/plugins/testing" \
  -Xswiftc -Xfrontend -Xswiftc -disable-cross-import-overlays \
  -Xlinker -F -Xlinker "$FW" \
  -Xlinker -rpath -Xlinker "$FW" \
  "$@"
