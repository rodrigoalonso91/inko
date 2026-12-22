#!/bin/bash
source "$(dirname "$0")/env.sh"
prepare
./Scripts/build.sh Release
mkdir -p dist
stage=$(mktemp -d "$TMPDIR/image.XXXXXX")
app="$stage/Inko.app"
ditto .build/Release/Inko.app "$app"
version=$(/usr/libexec/PlistBuddy -c 'Print CFBundleShortVersionString' "$app/Contents/Info.plist")
[[ "$version" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || exit 1
dmg="$ROOT/dist/Inko-$version.dmg"
if [[ -n "${INKO_SIGN_ID:-}" ]]; then
  codesign --force --options runtime --timestamp --sign "$INKO_SIGN_ID" "$app"
else
  codesign --force --options runtime --sign - "$app"
fi
codesign --verify --strict --deep --verbose "$app"
exe="$app/Contents/MacOS/Inko"
lipo -archs "$exe"
archs=$(lipo -archs "$exe")
[[ "$archs" == *arm64* && "$archs" == *x86_64* ]] || { echo "Falta una arquitectura" >&2; exit 1; }
otool -arch all -L "$exe" | tee .build/libraries.log
if grep -E '^[[:space:]]' .build/libraries.log | grep -Ev '^[[:space:]]+(/System/Library/|/usr/lib/)' ; then
  echo "Revisar biblioteca externa" >&2
  exit 1
fi
ln -s /Applications "$stage/Applications"
cp "$app/Contents/Resources/Inko.icns" "$stage/.VolumeIcon.icns"
xcrun SetFile -a C "$stage"
xcrun swift Scripts/Volume.swift "$stage"
hdiutil create -ov -fs HFS+ -format UDZO -volname Inko -srcfolder "$stage" "$dmg"
if [[ -n "${INKO_SIGN_ID:-}" ]]; then
  codesign --timestamp --sign "$INKO_SIGN_ID" "$dmg"
fi
hdiutil verify "$dmg"
mount=$(mktemp -d "$TMPDIR/volume.XXXXXX")
hdiutil attach -nobrowse -readonly -mountpoint "$mount" "$dmg"
trap 'hdiutil detach "$mount"' EXIT
[[ "$(readlink "$mount/Applications")" == /Applications ]]
codesign --verify --strict --deep "$mount/Inko.app"
if [[ -e dist/Inko.app || -L dist/Inko.app ]]; then
  mv dist/Inko.app "$TMPDIR/previous-$(uuidgen).app"
fi
ditto "$mount/Inko.app" dist/Inko.app
codesign --verify --strict --deep dist/Inko.app
echo "Imagen verificada: $dmg"
