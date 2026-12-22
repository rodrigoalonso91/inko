#!/bin/bash
source "$(dirname "$0")/env.sh"
prepare
./Scripts/build.sh
frameworks="$(xcrun --sdk macosx --show-sdk-platform-path)/Developer/Library/Frameworks"
bundle="$ROOT/.build/InkoTests.xctest"
mkdir -p "$bundle/Contents/MacOS"
xcrun swiftc -swift-version 5 -F "$frameworks" -I "$frameworks/../../usr/lib" -L "$frameworks/../../usr/lib" -Xlinker -rpath -Xlinker "$frameworks/../../usr/lib" -Xlinker -rpath -Xlinker "$frameworks" -emit-library Sources/Shortcuts/HotKeys.swift Sources/Drawing/*.swift Sources/Settings/*.swift Tests/*.swift -o "$bundle/Contents/MacOS/InkoTests"
xcrun xctest "$bundle" 2>&1 | tee .build/tests.log
grep -Eq 'Executed [1-9]' .build/tests.log
INKO_TEST_OUTPUT="$ROOT/.build" .build/Debug/Inko.app/Contents/MacOS/Inko --verify
