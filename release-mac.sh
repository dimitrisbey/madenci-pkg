#!/bin/bash
# Kullanım:  ./release-mac.sh /yol/MADENCI.vst3 1.4.3      (önce bir kez: npx wrangler login; önce ./build.sh)
# release.ps1'in macOS karşılığı: VST3 klasörünü zipler, R2'ye yükler, latest-mac.json'u EN SON yazar, kurulum betiğini yükler.
set -e
cd "$(dirname "$0")"
VST="${1%/}"; VER="$2"; BUCKET=madenci-releases
[ "$(basename "$VST")" = MADENCI.vst3 ] && [ -d "$VST/Contents" ] && [ -n "$VER" ] || { echo "Kullanım: $0 /yol/MADENCI.vst3 SÜRÜM"; exit 1; }
[ -f dist/install-mac.sh ] || { echo "Önce ./build.sh çalıştırın."; exit 1; }
Z="$PWD/dist/MADENCI-$VER-mac.zip"; rm -f "$Z"
# Mac'te ditto (imza/izinler/symlink korunur); Linux'ta zip -y
( cd "$(dirname "$VST")" && { command -v ditto >/dev/null && ditto -c -k --keepParent MADENCI.vst3 "$Z" || zip -qry "$Z" MADENCI.vst3; } )
HASH=$(shasum -a 256 "$Z" | cut -d' ' -f1)
printf '{"version":"%s","file":"vst/MADENCI-%s-mac.zip","sha256":"%s"}' "$VER" "$VER" "$HASH" > dist/latest-mac.json
npx wrangler r2 object put "$BUCKET/vst/MADENCI-$VER-mac.zip" --file "$Z" --remote
npx wrangler r2 object put "$BUCKET/installer/install-mac.sh" --file dist/install-mac.sh --content-type text/x-shellscript --cache-control no-cache --remote
# latest-mac.json en son: yarım kalan yükleme kullanıcıyı eksik sürüme yönlendirmez
npx wrangler r2 object put "$BUCKET/vst/latest-mac.json" --file dist/latest-mac.json --content-type application/json --cache-control no-cache --remote
echo "Tamam: $VER"
