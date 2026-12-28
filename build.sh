#!/bin/bash
# Kullanım: ./build.sh
# 1) madenci-midi.c'yi macOS arm64 + x86_64 için derler (pip install ziglang; Mac'te clang de olur: ARM/X86 ile hazır ikili verilebilir)
# 2) şablondaki yer tutucuları doldurur -> dist/install-mac.sh (R2'ye yüklenecek dosya)
set -e
cd "$(dirname "$0")"
mkdir -p build dist
if [ -z "$ARM" ] && [ -z "$X86" ]; then
  for a in aarch64 x86_64; do python3 -m ziglang cc -target $a-macos -Os -Wall -Wextra -o build/madenci-midi-$a src/madenci-midi.c; done
  ARM=build/madenci-midi-aarch64; X86=build/madenci-midi-x86_64
fi
for f in "$ARM" "$X86"; do gzip -9nc "$f" | openssl base64 > "$f.gz.b64"; done
PY="${DEVICE_PY:-src/device_MADENCI.py}"
awk -v a="$ARM.gz.b64" -v x="$X86.gz.b64" -v p="$PY" '
  function cat(f,  l) { while ((getline l < f) > 0) print l; close(f) }
  /^@@ARM64@@$/ { cat(a); next }
  /^@@X86_64@@$/ { cat(x); next }
  /^@@DEVICE_PY@@$/ { cat(p); next }
  { print }' src/install-mac.sh.in > "${OUT:-dist/install-mac.sh}"
bash -n "${OUT:-dist/install-mac.sh}"
[ "$(grep -c __MDNC_TOKEN__ "${OUT:-dist/install-mac.sh}")" = 1 ] || { echo "HATA: __MDNC_TOKEN__ dosyada tam 1 kez geçmeli"; exit 1; }
echo "${OUT:-dist/install-mac.sh} hazır"
