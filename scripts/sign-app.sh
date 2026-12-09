#!/usr/bin/env bash
# Firma NotchMac.app con el certificado autofirmado «NotchMac Self-Signed».
#
# Uso: scripts/sign-app.sh <ruta/NotchMac.app> [--allow-adhoc]
#
# Por qué no ad-hoc: macOS guarda los permisos (Accesibilidad, etc.) atados a
# la firma. Una firma ad-hoc cambia en cada compilación, así que tras cada
# actualización macOS trata la app como otra distinta y el permiso deja de
# valer aunque el interruptor siga encendido. Con un certificado fijo, el
# requisito de firma es «identifier com.fabiannavarrofonte.notchmac and
# certificate root = H"<huella>"», que no cambia entre versiones.
#
# El certificado no necesita ser de confianza para firmar. Su copia está en
# ~/Documents/NotchMac-Firma/NotchMac-SelfSigned.p12 (contraseña en el llavero,
# elemento «NotchMac firma p12») y en los secretos de GitHub
# NOTCHMAC_SIGN_P12 / NOTCHMAC_SIGN_P12_PASSWORD. Si se pierde y se crea otro,
# todos los usuarios tendrán que volver a dar los permisos una vez.
#
# Variables opcionales:
#   NOTCHMAC_SIGN_ID        huella SHA-1 o nombre de la identidad a usar
#   NOTCHMAC_SIGN_KEYCHAIN  llavero donde buscarla (CI usa uno temporal)
set -euo pipefail

APP="${1:?Falta la ruta del .app}"
ALLOW_ADHOC="${2:-}"
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
CERT_NAME="NotchMac Self-Signed"
# Huella del certificado publicado. Si cambia, los usuarios pierden los permisos.
EXPECTED_SHA1="475B067071ED69167668DE16C5D3EF496B88F0F2"

[[ -d "$APP" ]] || { echo "Error: no existe $APP" >&2; exit 2; }

KEYCHAIN_ARGS=()
if [[ -n "${NOTCHMAC_SIGN_KEYCHAIN:-}" ]]; then
  KEYCHAIN_ARGS=(--keychain "$NOTCHMAC_SIGN_KEYCHAIN")
fi

SIGN_ID="${NOTCHMAC_SIGN_ID:-}"
if [[ -z "$SIGN_ID" ]]; then
  # Sin -v: el certificado es autofirmado y macOS lo lista como «no de confianza».
  SIGN_ID="$(security find-identity -p codesigning ${NOTCHMAC_SIGN_KEYCHAIN:+"$NOTCHMAC_SIGN_KEYCHAIN"} 2>/dev/null \
    | awk -v name="\"$CERT_NAME\"" 'index($0, name) {print $2; exit}')"
fi

if [[ -z "$SIGN_ID" ]]; then
  if [[ "$ALLOW_ADHOC" == "--allow-adhoc" ]]; then
    echo "⚠️  No se encuentra el certificado «$CERT_NAME»; firmando ad-hoc (macOS volverá a pedir permisos)." >&2
    SIGN_ID="-"
  else
    echo "Error: no se encuentra el certificado «$CERT_NAME» en el llavero." >&2
    echo "Impórtalo desde ~/Documents/NotchMac-Firma/NotchMac-SelfSigned.p12" >&2
    exit 3
  fi
elif [[ "$SIGN_ID" != "$EXPECTED_SHA1" && "$SIGN_ID" != "-" ]]; then
  echo "⚠️  La identidad $SIGN_ID no es el certificado publicado ($EXPECTED_SHA1)." >&2
  echo "    Los usuarios que actualicen perderán los permisos de la app." >&2
fi

# Cada pieza por separado: un `--deep` quita los entitlements de la app
# (rompe los avisos de TCC) y deja el sandbox de Xcode en el helper.
for item in "$APP"/Contents/Helpers/* "$APP"/Contents/Frameworks/*.framework "$APP"/Contents/Frameworks/*.dylib; do
  [[ -e "$item" ]] || continue
  codesign --force ${KEYCHAIN_ARGS[@]+"${KEYCHAIN_ARGS[@]}"} --sign "$SIGN_ID" "$item" >/dev/null
done
codesign --force ${KEYCHAIN_ARGS[@]+"${KEYCHAIN_ARGS[@]}"} --sign "$SIGN_ID" \
  --entitlements "$ROOT/NotchMac/NotchMac.entitlements" \
  "$APP" >/dev/null

codesign --verify --strict "$APP"
