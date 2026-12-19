#!/bin/zsh
set -eu
cd "${0:A:h}"
mkdir -p .build
flags=(-target "$(uname -m)-apple-macosx14.0" -swift-version 5 -parse-as-library -D SUITE_TESTS -D SUITE_AGENT)
common=(SuiteUI.swift AgentTransport.swift Suite/Shared/*.swift)
swiftc "${flags[@]}" -D BARTRAIL "${common[@]}" Suite/Tests/TransportTests.swift -o .build/test-transport
.build/test-transport
for name in Trail WindowTrail ClipTrail BarTrail; do
  kind=${(U)name}
  if [[ "$name" == "Trail" ]]; then kind=LAUNCHER; fi
  swiftc "${flags[@]}" -D "$kind" "${common[@]}" Suite/"$name"/*.swift Suite/Tests/"${name}Tests.swift" -o ".build/test-$name"
  ".build/test-$name"
done
python3 Suite/Tests/check-package.py ".build/Trail Suite"
swiftc "${flags[@]}" -D BARTRAIL -D BRIDGE AgentTransport.swift Suite/Shared/UtilityTool.swift Suite/BarTrail/Tools.swift -o .build/test-bar-bridge
swiftc "${flags[@]}" -D BARTRAIL "${common[@]}" Suite/BarTrail/*.swift Suite/Tests/BarConnection.swift -o .build/test-bar-connection
.build/test-bar-connection
