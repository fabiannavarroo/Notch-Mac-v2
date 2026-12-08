#!/usr/bin/env bash
# Genera el instalador DMG de NotchMac en local.
#
# Uso:
#   scripts/make-dmg.sh                 # compila Release y crea build/NotchMac-<versión>.dmg
#   scripts/make-dmg.sh ruta/NotchMac.app   # empaqueta un .app ya compilado
#
# La primera vez crea un entorno Python aislado en build/dmg-venv con las
# dependencias fijadas por hash de Configuration/dmg/requirements.txt.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

APP_NAME="NotchMac"
DERIVED="$ROOT/build/Release"

sign_app() {
  local app="$1"
  local helper="$app/Contents/XPCServices/BoringNotchXPCHelper.xpc"
  if [[ -d "$helper" ]]; then
    codesign --force --sign - --entitlements "$ROOT/BoringNotchXPCHelper/BoringNotchXPCHelper.entitlements" "$helper" >/dev/null
  fi
  for fw in "$app"/Contents/Frameworks/*.framework "$app"/Contents/Frameworks/*.dylib; do
    [[ -e "$fw" ]] || continue
    codesign --force --sign - "$fw" >/dev/null
  done
  codesign --force --sign - --entitlements "$ROOT/NotchMac/NotchMac.entitlements" "$app" >/dev/null
}

if [[ $# -ge 1 ]]; then
  APP="$1"
else
  echo "Compilando $APP_NAME (Release)…"
  xcodebuild -project "$ROOT/$APP_NAME.xcodeproj" -scheme "$APP_NAME" -configuration Release \
    -derivedDataPath "$DERIVED" CODE_SIGNING_ALLOWED=NO build -quiet
  APP="$DERIVED/Build/Products/Release/$APP_NAME.app"
  sign_app "$APP"
fi

[[ -d "$APP" ]] || { echo "Error: no se encuentra $APP" >&2; exit 1; }

VERSION="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' "$APP/Contents/Info.plist" 2>/dev/null || echo dev)"

VENV="$ROOT/build/dmg-venv"
if [[ ! -x "$VENV/bin/dmgbuild" ]]; then
  echo "Instalando dmgbuild en $VENV…"
  python3 -m venv "$VENV"
  "$VENV/bin/python" -m pip install --quiet --require-hashes -r "$ROOT/Configuration/dmg/requirements.txt"
fi
export PATH="$VENV/bin:$PATH"

OUT="$ROOT/build/$APP_NAME-$VERSION.dmg"
"$ROOT/Configuration/dmg/create_dmg.sh" "$APP" "$OUT" "$APP_NAME"
