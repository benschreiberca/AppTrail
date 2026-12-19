#!/bin/zsh
set -eu
cd "${0:A:h}"
out=".build/AppTrail.app"
contents="$out/Contents"
mkdir -p "$contents/MacOS" "$contents/Resources" ".build/AppTrail.iconset"
plutil -lint Info.plist
cp Info.plist "$contents"
swift Icon.swift .build/AppTrail.iconset "$contents/Resources/AppTrail.icns"
swiftc -swift-version 5 -target "$(uname -m)-apple-macosx14.0" -parse-as-library -O AppTrail.swift ScanCore.swift SuiteUI.swift AgentTransport.swift AgentControl.swift -o "$contents/MacOS/AppTrail"
swiftc -swift-version 5 -target "$(uname -m)-apple-macosx14.0" -parse-as-library -O -D BRIDGE AgentTransport.swift -o "$contents/MacOS/apptrail-mcp"
codesign --force --sign - --identifier local.apptrail.mcp "$contents/MacOS/apptrail-mcp"
codesign --force --sign - --identifier local.apptrail.Uninstaller "$out"
codesign --verify --strict --verbose=2 "$out"
echo "Built $PWD/$out"
