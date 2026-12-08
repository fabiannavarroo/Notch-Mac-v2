#!/usr/bin/env bash
# Crea el DMG de NotchMac con dmgbuild (sin AppleScript ni Finder, funciona en CI).
# Uso: ./create_dmg.sh <ruta.app> <salida.dmg> [nombre_volumen]
# Requiere dmgbuild en el PATH:
#   python3 -m pip install --require-hashes -r Configuration/dmg/requirements.txt
set -euo pipefail

APP_PATH="${1:?Falta la ruta del .app}"
DMG_OUTPUT="${2:?Falta la ruta del .dmg de salida}"
VOLUME_NAME="${3:-NotchMac}"

DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT="$(cd "$DIR/../.." && pwd)"

[ -d "$APP_PATH" ] || { echo "Error: no existe el .app: $APP_PATH" >&2; exit 2; }
command -v dmgbuild >/dev/null 2>&1 || {
  echo "Error: falta dmgbuild. Instálalo con: python3 -m pip install --require-hashes -r $DIR/requirements.txt" >&2
  exit 3
}

# Fondo Retina: 1x + 2x combinados en un único TIFF.
BG_DIR="$DIR/.background"
mkdir -p "$BG_DIR"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
swift "$DIR/make-background.swift" "$TMP/bg.png" 1
swift "$DIR/make-background.swift" "$TMP/bg@2x.png" 2
tiffutil -cathidpicheck "$TMP/bg.png" "$TMP/bg@2x.png" -out "$BG_DIR/background.tiff" >/dev/null

export DMG_APP_PATH="$(cd "$(dirname "$APP_PATH")" && pwd)/$(basename "$APP_PATH")"
export DMG_VOLUME_NAME="$VOLUME_NAME"
export DMG_BACKGROUND="$BG_DIR/background.tiff"
export DMG_VOLUME_ICON="$ROOT/branding/NotchMac.icns"

rm -f "$DMG_OUTPUT"
dmgbuild -s "$DIR/dmgbuild_settings.py" "$VOLUME_NAME" "$DMG_OUTPUT"
echo "DMG creado: $DMG_OUTPUT"
