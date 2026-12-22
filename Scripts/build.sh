#!/bin/bash
source "$(dirname "$0")/env.sh"
prepare
[[ "${1:-Debug}" == Debug || "${1:-Debug}" == Release ]] || { echo "Usar Debug o Release" >&2; exit 1; }
options=()
if [[ "${1:-Debug}" == Release ]]; then options=("ARCHS=arm64 x86_64" ONLY_ACTIVE_ARCH=NO); else options=("ARCHS=$(uname -m)"); fi
xcodebuild -quiet -project Inko.xcodeproj -scheme Inko -configuration "${1:-Debug}" -destination "platform=macOS,arch=$(uname -m)" -derivedDataPath "$ROOT/.build/DerivedData" MODULE_CACHE_DIR="$CLANG_MODULE_CACHE_PATH" CONFIGURATION_BUILD_DIR="$ROOT/.build/${1:-Debug}" CODE_SIGN_IDENTITY=- "${options[@]}" build
