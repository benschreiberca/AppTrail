#!/bin/zsh
set -eu
cd "${0:A:h}"
mkdir -p .build
swiftc -O -parse-as-library -D TESTING BentoClean.swift ScanCore.swift SuiteUI.swift Benchmark.swift -o .build/benchmark
.build/benchmark "$@"
