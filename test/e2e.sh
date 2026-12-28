#!/bin/bash
# Uçtan uca: yamalı Worker (Node) + installer betiği (sahte macOS komutlarıyla). Gerçek CoreMIDI/launchd DEĞİL.
set -e
cd "$(dirname "$0")"; T=$(mktemp -d); R="$PWD/.."
[ -d node_modules/stripe ] || npm i --silent --no-audit --no-fund stripe >/dev/null
cp "$R/website/src/worker.js" "$T/worker.mjs"; ln -s "$PWD/node_modules" "$T/node_modules"
mkdir -p "$T/r2/vst" "$T/r2/installer" "$T/home/Documents/Image-Line/FL Studio"
cp "$R/r2/vst/"* "$T/r2/vst/"
ARM=$PWD/stubs/fake-helper.sh X86=$PWD/stubs/fake-helper.sh OUT="$T/r2/installer/install-mac.sh" "$R/build.sh" >/dev/null
node mock-server.mjs "$T/worker.mjs" "$T/r2" 8799 >/dev/null & SRV=$!; trap 'kill $SRV 2>/dev/null; pkill -f "sleep 120" 2>/dev/null' EXIT
sleep 1.5; B=http://127.0.0.1:8799
chk() { [ "$2" = "$3" ] && echo "ok   $1" || { echo "FAIL $1: bekl=$3 gelen=$2"; exit 1; }; }
chk "mac-installer geçersiz jeton" "$(curl -s -o /dev/null -w '%{http_code}' "$B/api/mac-installer?t=abc")" 403
chk "vst/latest jetonsuz" "$(curl -s -o /dev/null -w '%{http_code}' "$B/api/vst/latest?platform=mac")" 403
CMD=$(curl -s -H "Cookie: sid=$(printf 'a%.0s' {1..64})" "$B/api/mac-cmd" | sed -n 's/.*"cmd":"\(.*\)"}/\1/p' | sed 's/\\"/"/g')
case $CMD in curl*api/mac-installer?t=7.*\|\ bash) echo "ok   mac-cmd: ${CMD:0:80}..." ;; *) echo "FAIL mac-cmd: $CMD"; exit 1 ;; esac
printf '{"version":"9.9.9","file":"vst/MADENCI-9.9.9.vst3","sha256":"%064d"}' 0 > "$T/r2/vst/latest.json"
WT=$(curl -s -H "X-Token: $(printf '%s' "${CMD#*t=}" | sed 's/".*//')" "$B/api/vst/latest"); case $WT in *9.9.9*"MADENCI-9.9.9.vst3"*) echo "ok   Windows (platform yok) hâlâ latest.json" ;; *) echo "FAIL windows: $WT"; exit 1 ;; esac
export HOME="$T/home" PATH="$PWD/stubs:$PATH" MADENCI_API=$B
echo "--- installer (başarılı yol)"
eval "$CMD" 2>&1 | sed 's/^/  | /'
chk "VST klasörü" "$(test -x "$HOME/Library/Audio/Plug-Ins/VST3/MADENCI.vst3/Contents/MacOS/MADENCI" && echo yes)" yes
chk "VST ikilisi özdeş" "$(unzip -p "$R"/r2/vst/MADENCI-1.4.3-mac.zip MADENCI.vst3/Contents/MacOS/MADENCI | cmp - "$HOME/Library/Audio/Plug-Ins/VST3/MADENCI.vst3/Contents/MacOS/MADENCI" && echo same)" same
chk "FL script" "$(cmp "$HOME/Documents/Image-Line/FL Studio/Settings/Hardware/MADENCI/device_MADENCI.py" "$R/src/device_MADENCI.py" && echo same)" same
chk "plist" "$(grep -c 'com.madenci.midiport' "$HOME/Library/LaunchAgents/com.madenci.midiport.plist")" 1
echo "--- installer (port açılmazsa hata vermeli)"; rm -f "$HOME/.fakeport"
set +e; FAKE_NO_START=1 bash -c "$CMD" > "$T/fail.out" 2>&1; rc=$?; set -e
chk "port yoksa çıkış kodu" "$rc" 1; grep -q "MIDI portu doğrulanamadı" "$T/fail.out" && echo "ok   hata mesajı"
echo "--- sha bozuksa reddetmeli"; printf '{"version":"1.4.3","file":"vst/MADENCI-1.4.3-mac.zip","sha256":"%064d"}' 0 > "$T/r2/vst/latest-mac.json"
set +e; bash -c "$CMD" > "$T/sha.out" 2>&1; rc=$?; set -e
chk "sha uyuşmazlığı çıkış kodu" "$rc" 1; grep -q "SHA-256 uyuşmuyor" "$T/sha.out" && echo "ok   sha hata mesajı"
echo "TÜMÜ TAMAM"
