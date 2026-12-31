#!/bin/bash
# Reconstroi /Library/KernelCollections/AuxiliaryKernelExtensions.kc de forma atomica
# incluindo todas as kexts presentes em /Library/Extensions (Intel TGL + NullMoth).
#
# Uso: sudo bash rebuild-auxkc.sh
set -euo pipefail
export PATH=/usr/bin:/bin:/usr/sbin:/sbin

[ "$(id -u)" = 0 ] || { echo "Execute com sudo."; exit 1; }

AUXKC="/Library/KernelCollections/AuxiliaryKernelExtensions.kc"
WORK=$(mktemp -d /Library/KernelCollections/.G15AuxKC.XXXXXX)
trap 'rm -rf -- "$WORK" 2>/dev/null || true' EXIT

ARGS=(create -n aux -x -z -V release -r /Library/Extensions --allow-missing-kdk)
for kext in /Library/Extensions/*.kext; do
  [ -d "$kext" ] && ARGS+=(-p "$kext")
done

echo "Reconstruindo AuxiliaryKernelExtensions.kc..."
/usr/bin/kmutil "${ARGS[@]}" \
  -B /System/Library/KernelCollections/BootKernelExtensions.kc \
  -S /System/Library/KernelCollections/SystemKernelExtensions.kc \
  -A "$WORK/AuxiliaryKernelExtensions.kc" --no-authentication

chmod 0644 "$WORK/AuxiliaryKernelExtensions.kc"
mv -f "$WORK/AuxiliaryKernelExtensions.kc" "$AUXKC"
rm -rf -- "$WORK"
trap - EXIT

echo ""
echo "=== Kexts de GPU presentes no novo AuxKC ==="
kmutil inspect -a x86_64 -A "$AUXKC" | grep -iE "IntelTGL|nullmoth|NVRM|NVAccel" || true
echo ""
echo "Concluido! Reinicie o macOS para carregar o novo AuxKC."
