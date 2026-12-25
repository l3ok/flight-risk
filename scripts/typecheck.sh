#!/bin/sh
# Type-checks the generated app playground on Linux against stand-ins for Apple's frameworks.
# Catches wrong types, names and arguments; it can't say what the app looks like.
set -e
cd "$(dirname "$0")/.."
out=$(mktemp -d)
for m in CoreText SwiftUI UIKit AVFoundation Security FluidAudio; do
    swiftc -swift-version 5 -emit-module -parse-as-library -module-name $m -I "$out" -o "$out/$m.swiftmodule" scripts/typecheck/$m.swift
done
# Both kinds of zip; the one with Kokoro inside comes last, so that's the one left in dist.
for kind in --no-kokoro ""; do
[ -z "$kind" ] || mv "$out/FluidAudio.swiftmodule" "$out/hidden"
python3 scripts/make_playground.py $kind >/dev/null
find dist/FlightRisk.swiftpm -maxdepth 1 -name '*.swift' ! -name Package.swift -print0 |
    xargs -0 swiftc -swift-version 5 -typecheck -parse-as-library -module-name AppModule -I "$out" \
        -Xfrontend -warn-long-expression-type-checking=400 -Xfrontend -warn-long-function-bodies=1500
[ -z "$kind" ] || mv "$out/hidden" "$out/FluidAudio.swiftmodule"
done
echo "types check out"
