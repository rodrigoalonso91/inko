#!/bin/bash
source "$(dirname "$0")/env.sh"
prepare
version=$(/usr/libexec/PlistBuddy -c 'Print CFBundleShortVersionString' dist/Inko.app/Contents/Info.plist)
dmg="$ROOT/dist/Inko-$version.dmg"
[[ -f "$dmg" ]] || { echo "Ejecuta Scripts/package.sh primero" >&2; exit 1; }
mount=$(mktemp -d "$TMPDIR/check.XXXXXX")
outside=$(mktemp -d /private/tmp/Inko-Test.XXXXXXXX)
cleanup() {
  if [[ -n "${pid:-}" ]]; then
    kill -TERM "$pid"
    wait "$pid" 2>/dev/null || [[ $? == 143 ]]
  fi
  if [[ -n "${mounted:-}" ]]; then hdiutil detach "$mount"; fi
  if [[ "$outside" =~ ^/private/tmp/Inko-Test\.[[:alnum:]]{8}$ && ! -L "$outside" ]]; then
    rm -rf "$outside/Inko.app"
    rmdir "$outside"
  fi
}
trap cleanup EXIT
hdiutil attach -readonly -nobrowse -mountpoint "$mount" "$dmg"
mounted=yes
ditto "$mount/Inko.app" "$outside/Inko.app"
hdiutil detach "$mount"
mounted=
cd "$outside"
codesign --verify --strict --deep Inko.app
env -u CLANG_MODULE_CACHE_PATH -u SWIFT_MODULE_CACHE_PATH -u TMPDIR ./Inko.app/Contents/MacOS/Inko &
pid=$!
for delay in 2 3 5; do
  sleep "$delay"
  ps -p "$pid" -o pid,etime,%cpu,rss,command
done
open_files=$(lsof -p "$pid" -d "^0,^1,^2" -a -Fn)
if grep -F "n$ROOT/" <<< "$open_files"; then
  echo "Hay archivos abiertos del proyecto" >&2
  exit 1
fi
echo "Instalación independiente verificada"
