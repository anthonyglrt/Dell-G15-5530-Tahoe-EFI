#!/bin/bash
# Patch DPCD 0x2200 (0x1df8a: 78 04 -> 90 90) em AppleIntelTGLGraphicsFramebuffer.kext
# Necessario para paineis internos BOE 1920x1080 @ 120 Hz eDP (Dell G15 5530) no WhateverXe-Graphics 0.4.6.
#
# Uso:
#   bash patch-dpcd2200-120hz.sh status
#   sudo bash patch-dpcd2200-120hz.sh apply
#   sudo SIGN_IDENTITY="Sua Identidade Local" bash patch-dpcd2200-120hz.sh apply
#   sudo bash patch-dpcd2200-120hz.sh remove
#
# Apos aplicar ou remover, reconstrua o AuxKC com: sudo bash rebuild-auxkc.sh
set -euo pipefail
export PATH=/usr/bin:/bin:/usr/sbin:/sbin

KEXT="/Library/Extensions/AppleIntelTGLGraphicsFramebuffer.kext"
BIN="$KEXT/Contents/MacOS/AppleIntelTGLGraphicsFramebuffer"
BACKUP_DIR="/Library/G15-uhd/backup-fb-dpcd2200"
ORIG_HEX="807dce00781148ff056a8c0b00807dae00780431dbeb39"
PATCH_HEX="807dce00781148ff056a8c0b00807dae00909031dbeb39"
WEX_ANCHOR="488b45a0488b4da848894b0848890344887308"

[ -f "$BIN" ] || { echo "ERRO: $BIN nao encontrado (instale WhateverXe-Graphics 0.4.6 primeiro)."; exit 1; }

rd() { od -An -tx1 -j "$2" -N"$3" "$1" | tr -d " \n"; }
state() {
  local cur
  cur=$(rd "$BIN" $((0x1df79)) 23)
  if [ "$cur" = "$ORIG_HEX" ]; then echo "original"
  elif [ "$cur" = "$PATCH_HEX" ]; then echo "aplicado"
  else echo "desconhecido ($cur)"; fi
}

sign_kext() {
  local id="${SIGN_IDENTITY:--}"
  if [ "$id" = "-" ]; then
    codesign --force --sign - --timestamp=none "$KEXT"
  else
    codesign --force --sign "$id" --keychain /Library/Keychains/System.keychain --timestamp=none "$KEXT"
  fi
  codesign --verify --deep --strict "$KEXT"
}

case "${1:-status}" in
  status)
    echo "DPCD 0x2200 (120Hz BOE eDP): $(state)"
    ;;
  apply)
    [ "$(id -u)" = 0 ] || { echo "Execute com sudo."; exit 1; }
    st=$(state)
    if [ "$st" = "aplicado" ]; then
      echo "DPCD 0x2200: ja aplicado."
      exit 0
    fi
    [ "$st" = "original" ] || { echo "ERRO: bytes inesperados ($st). Nada alterado."; exit 1; }
    wex=$(rd "$BIN" $((0x1dfac)) 19)
    [ "$wex" = "$WEX_ANCHOR" ] || { echo "ERRO: ancora WhateverXe inesperada em 0x1dfac ($wex)."; exit 1; }

    mkdir -p "$BACKUP_DIR"
    [ -d "$BACKUP_DIR/AppleIntelTGLGraphicsFramebuffer.kext" ] || cp -Rp "$KEXT" "$BACKUP_DIR/"

    printf '\x90\x90' | dd of="$BIN" bs=1 seek=$((0x1df8a)) conv=notrunc 2>/dev/null
    [ "$(state)" = "aplicado" ] || { echo "ERRO: verificacao pos-patch falhou!"; exit 1; }
    sign_kext
    echo "DPCD 0x2200: aplicado e assinado ($([ "${SIGN_IDENTITY:--}" = "-" ] && echo "ad-hoc" || echo "$SIGN_IDENTITY"))."
    echo "Agora execute: sudo bash rebuild-auxkc.sh"
    ;;
  remove)
    [ "$(id -u)" = 0 ] || { echo "Execute com sudo."; exit 1; }
    if [ -d "$BACKUP_DIR/AppleIntelTGLGraphicsFramebuffer.kext" ]; then
      rm -rf "$KEXT"
      cp -Rp "$BACKUP_DIR/AppleIntelTGLGraphicsFramebuffer.kext" "$KEXT"
      echo "DPCD 0x2200: kext original restaurada do backup."
      echo "Agora execute: sudo bash rebuild-auxkc.sh"
    else
      echo "ERRO: backup nao encontrado em $BACKUP_DIR."
      exit 1
    fi
    ;;
  *)
    echo "Uso: bash $0 status | sudo bash $0 apply | sudo bash $0 remove"
    exit 1
    ;;
esac
