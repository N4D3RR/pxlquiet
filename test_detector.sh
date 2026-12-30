#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
SDK=/Library/Developer/CommandLineTools/SDKs/MacOSX.sdk
SWIFT=/Library/Developer/CommandLineTools/usr/bin/swiftc
mkdir -p build/cache
flags=(-O -swift-version 5 -sdk "$SDK" -I "$SDK/usr/include/libxml2" -module-cache-path build/cache)
"$SWIFT" "${flags[@]}" Sources/HTMLDetector.swift Tests/DetectorTests.swift -lxml2 -o build/detector-tests
build/detector-tests
"$SWIFT" "${flags[@]}" Sources/HTMLDetector.swift Sources/DetectorCatalog.swift Tests/DetectorCatalogTests.swift -lxml2 -o build/catalog-tests
build/catalog-tests
"$SWIFT" "${flags[@]}" Sources/HTMLDetector.swift Sources/DetectorCatalog.swift Sources/InspectCLI.swift -lxml2 -o build/pxlquiet-inspect
build/pxlquiet-inspect Sources/rules.json Sources/catalog.json Tests/demo.html | python3 -c 'import json,sys;r=json.load(sys.stdin);assert r=={"catalogMatches":1,"suspectedPixels":1,"matchedVendorLabels":{"GitHub":1},"incomplete":False},r;print("PASS: offline CLI fixture",r)'
