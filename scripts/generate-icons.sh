#!/usr/bin/env bash
# Regenera todos los iconos de NotchMac a partir de los SVG de branding/.
# Uso: scripts/generate-icons.sh
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
BRAND="$ROOT/branding"
ASSETS="$ROOT/NotchMac/Assets.xcassets"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

# Renderizador SVG -> PNG nativo (AppKit), sin dependencias externas.
swiftc -O "$ROOT/scripts/svg2png.swift" -o "$TMP/svg2png" 2>/dev/null
R="$TMP/svg2png"

# 1. AppIcon (Dock, Finder, Launchpad)
ICONSET="$ASSETS/AppIcon.appiconset"
for s in 16 32 128 256 512; do
  "$R" "$BRAND/app-icon.svg" "$ICONSET/icon_${s}.png" "$s"
  "$R" "$BRAND/app-icon.svg" "$ICONSET/icon_${s}@2x.png" "$((s * 2))"
done

# 2. .icns (instalador DMG, icono de volumen)
mkdir -p "$TMP/NotchMac.iconset"
cp "$ICONSET"/icon_*.png "$TMP/NotchMac.iconset/"
iconutil -c icns "$TMP/NotchMac.iconset" -o "$BRAND/NotchMac.icns"

# 3. Icono de barra de menús (plantilla monocroma; macOS la tiñe sola)
for scale in 1 2 3; do
  suffix=""; [ "$scale" -gt 1 ] && suffix="@${scale}x"
  "$R" "$BRAND/menubar.svg" "$ASSETS/logo.imageset/menubar${suffix}.png" "$((18 * scale))"
done

# 4. Logo a sangre (bienvenida, animación de inicio, ajustes)
"$R" "$BRAND/app-icon-fullbleed.svg" "$ASSETS/logo2.imageset/icon.png" 1024

# 5. Copias de referencia
"$R" "$BRAND/app-icon.svg" "$BRAND/app-icon-1024.png" 1024

echo "Iconos regenerados."
