#!/bin/sh
# Type-checks the generated app playground on Linux against stand-ins for Apple's frameworks.
# Catches wrong types, names and arguments; it can't say what the app looks like.
set -e
cd "$(dirname "$0")/.."
python3 scripts/make_playground.py >/dev/null
out=$(mktemp -d)
for m in CoreText SwiftUI UIKit AVFoundation Security; do
    swiftc -swift-version 5 -emit-module -parse-as-library -module-name $m -I "$out" -o "$out/$m.swiftmodule" scripts/typecheck/$m.swift
done
find dist/FlightRisk.swiftpm -maxdepth 1 -name '*.swift' ! -name Package.swift -print0 |
    xargs -0 swiftc -swift-version 5 -typecheck -parse-as-library -module-name AppModule -I "$out" \
        -Xfrontend -warn-long-expression-type-checking=400 -Xfrontend -warn-long-function-bodies=1500
echo "types check out"
