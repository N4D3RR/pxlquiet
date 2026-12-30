#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
SDK=/Library/Developer/CommandLineTools/SDKs/MacOSX.sdk
SWIFT=/Library/Developer/CommandLineTools/usr/bin/swiftc
export SDKROOT="$SDK"
mkdir -p build/cache build/rule-test
export CLANG_MODULE_CACHE_PATH="$PWD/build/cache"
STAGE="$(mktemp -d /tmp/pxlquiet-build.XXXXXX)"
trap 'rm -rf "$STAGE"' EXIT
APP="$STAGE/PxlQuiet.app"
EXT="$APP/Contents/PlugIns/PxlQuietBlocker.appex"
mkdir -p "$APP/Contents/Resources" "$APP/Contents/MacOS" "$EXT/Contents/MacOS" "$EXT/Contents/Resources"
cp Sources/Host.plist "$APP/Contents/Info.plist"
cp Sources/Extension.plist "$EXT/Contents/Info.plist"
cp Sources/rules.json "$EXT/Contents/Resources/rules.json"
cp Sources/THIRD_PARTY_LICENSES.txt "$EXT/Contents/Resources/"
cp Sources/THIRD_PARTY_LICENSES.txt "$APP/Contents/Resources/"
cp LICENSE "$APP/Contents/Resources/LICENSE.txt"
cp LICENSE "$EXT/Contents/Resources/LICENSE.txt"
cp Sources/catalog.json "$APP/Contents/Resources/"
cp Sources/rules.json "$APP/Contents/Resources/"
cp Tests/InspectorDemo.eml "$APP/Contents/Resources/"
"$SWIFT" -swift-version 5 -parse-as-library -sdk "$SDK" -target arm64-apple-macos14.0 -module-name PxlQuietHost -I "$SDK/usr/include/libxml2" -O Sources/Host.swift Sources/HTMLDetector.swift Sources/DetectorCatalog.swift Sources/MessageInspector.swift Sources/LocalReportStore.swift -lxml2 -framework CryptoKit -framework AppKit -framework MailKit -o "$APP/Contents/MacOS/PxlQuiet"
# Link the extension with the Foundation entry point, rather than a standalone app main.
cp Sources/ExtensionMain.swift build/main.swift
"$SWIFT" -swift-version 5 -sdk "$SDK" -target arm64-apple-macos14.0 -module-name PxlQuietBlocker Sources/Blocker.swift build/main.swift -framework Foundation -framework MailKit -Xlinker -e -Xlinker _NSExtensionMain -o "$EXT/Contents/MacOS/PxlQuietBlocker"
"$SWIFT" -swift-version 5 -sdk "$SDK" -target arm64-apple-macos14.0 Tests/CompileRules.swift -framework WebKit -o build/compile-rules
python3 -B Tests/test_rules.py
python3 -B Tests/test_expanded.py
python3 -B Tests/test_reliability.py
bash test_detector.sh
"$SWIFT" -O -swift-version 5 -sdk "$SDK" -I "$SDK/usr/include/libxml2" -module-cache-path build/cache Sources/HTMLDetector.swift Sources/MessageInspector.swift Tests/MIMEInspectorTests.swift -lxml2 -o build/mime-tests
build/mime-tests
"$SWIFT" -O -swift-version 5 -sdk "$SDK" -I "$SDK/usr/include/libxml2" -module-cache-path build/cache Sources/HTMLDetector.swift Sources/LocalReportStore.swift Tests/ReportTests.swift -lxml2 -framework CryptoKit -o build/report-tests
build/report-tests
build/compile-rules Sources/rules.json build/rule-test
plutil -lint "$APP/Contents/Info.plist" "$EXT/Contents/Info.plist" Sources/Sandbox.entitlements Sources/Host.entitlements
codesign --force --sign - --entitlements Sources/Sandbox.entitlements "$EXT"
codesign --force --sign - --entitlements Sources/Host.entitlements "$APP"
codesign --verify --deep --strict --verbose=2 "$APP"
"$APP/Contents/MacOS/PxlQuiet" --self-test
/usr/bin/file "$APP/Contents/MacOS/PxlQuiet" "$EXT/Contents/MacOS/PxlQuietBlocker"
ditto -c -k --keepParent "$APP" "$PWD/build/PxlQuiet.zip"
echo "BUILD COMPLETE: $PWD/build/PxlQuiet.zip"
