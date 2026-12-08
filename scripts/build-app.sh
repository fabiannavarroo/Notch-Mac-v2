#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
APP_NAME="NotchMac"
SCHEME="NotchMac"
PROJECT="$ROOT_DIR/${SCHEME}.xcodeproj"
DERIVED="$ROOT_DIR/build"
APP_PATH="$DERIVED/Build/Products/Debug/${APP_NAME}.app"

cd "$ROOT_DIR"

# Kill running instance (silent if not running)
pkill -9 -f "$APP_NAME.app/Contents/MacOS/$APP_NAME" 2>/dev/null || true

# Build (quiet — only errors)
xcodebuild \
  -project "$PROJECT" \
  -scheme "$SCHEME" \
  -configuration Debug \
  -derivedDataPath "$DERIVED" \
  CODE_SIGNING_ALLOWED=NO \
  build -quiet

# Sign the same way the release workflow does (release-fork.yml) so local
# builds behave like shipped ones. A plain `--deep --sign -` strips entitlements
# (breaks TCC prompts) and lets Xcode's default sandbox stick on the helper,
# which blocks DisplayServices brightness writes. Sign each piece explicitly.
#
# Se firma con el certificado «Apple Development» si existe: una firma ad-hoc
# (`-`) cambia en cada compilación y macOS vuelve a pedir todos los permisos
# como si fuera otra app. Con un certificado fijo los permisos se mantienen.
SIGN_ID="${NOTCHMAC_SIGN_ID:-$(security find-identity -v -p codesigning 2>/dev/null | awk -F'"' '/Apple Development/ {print $2; exit}')}"
SIGN_ID="${SIGN_ID:--}"
for FW in "$APP_PATH"/Contents/Helpers/* "$APP_PATH"/Contents/Frameworks/*.framework "$APP_PATH"/Contents/Frameworks/*.dylib; do
  [[ -e "$FW" ]] || continue
  codesign --force --sign "$SIGN_ID" "$FW" >/dev/null
done
codesign --force --sign "$SIGN_ID" \
  --entitlements "$ROOT_DIR/NotchMac/NotchMac.entitlements" \
  "$APP_PATH" >/dev/null

echo "$APP_PATH"

# Launch if --open passed (or no arg)
if [[ "${1:-}" == "--no-open" ]]; then
  exit 0
fi
open "$APP_PATH"
