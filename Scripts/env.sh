set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."
ROOT="$(pwd -P)"
[[ "$ROOT" != / && -f Inko.xcodeproj/project.pbxproj && -f Scripts/env.sh ]] || exit 1
for dir in .build .cache dist; do
  [[ ! -L "$dir" ]] || { echo "Ruta insegura: $dir" >&2; exit 1; }
done
prepare() {
  xcrun --find xcodebuild >/dev/null && xcrun --sdk macosx --show-sdk-path >/dev/null || { echo "Se requiere Xcode con SDK de macOS" >&2; exit 1; }
  export TMPDIR="$ROOT/.build/tmp/" CLANG_MODULE_CACHE_PATH="$ROOT/.cache/modules" SWIFT_MODULE_CACHE_PATH="$ROOT/.cache/modules"
  mkdir -p "$TMPDIR" "$CLANG_MODULE_CACHE_PATH"
}
