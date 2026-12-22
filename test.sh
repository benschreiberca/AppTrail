#!/bin/zsh
set -eu
cd "${0:A:h}"
mkdir -p .build
swiftc -swift-version 5 -parse-as-library -D TESTING BentoClean.swift ScanCore.swift SuiteUI.swift Tests.swift -o .build/tests
.build/tests
