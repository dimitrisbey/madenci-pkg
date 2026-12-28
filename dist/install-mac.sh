#!/bin/bash
# MADENCI macOS kurulumu. Profil sayfasındaki komutla çalışır:  curl -fsSL "https://maadenci.com/api/mac-installer?t=..." | bash
# Worker, TOK satırındaki yer tutucunun (dosyada yalnız orada geçer; Worker ilk eşleşmeyi değiştirir) yerine kullanıcının jetonunu koyar.
# Yaptığı iş: VST3'ü siteden indirir (SHA-256 doğrular) > FL Studio varsa script'i yazar > CoreMIDI'de "MADENCI" portunu
# açan küçük yardımcıyı LaunchAgent olarak kurar > portu uçtan uca sınar. Yönetici (sudo) gerekmez.
TOK="__MDNC_TOKEN__"
API="${MADENCI_API:-https://maadenci.com}"

say() { printf '%s\n' "$*"; }
die() { printf '\n✗ %s\n' "$*" >&2; exit 1; }

emit_arm64() { cat <<'B64'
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
fdP9+zTzIdG/MmBNs7597kBNRUvcrm67hyEd4u2artCO/p5iH6Rp3u6Q225T0RHx
crHgliIIgiAIgiAIgiAIgiAIgiAIgiAIgiAIgiAIgiAIgiAIgiAIgiAIgiAIgiAI
giAIgiAIgiAIgiAIgiAIgiAIgiAIgiB/AzX8/4+Xed7E8008j/C8l+cP83wXz/cU
X/p/fiMIgiAIgiAIgiAIgiAIgiAIgiAIgiAIgiAIgiAIgiAIgiAIgiAIgiAIgiAI
giAI8rcxZx65j+YGkRVFMa2Iahi95N45A3KkPxoBQ6Jdadd0MFMjISa0i0TjvapO
QJp+qsz+mCOKZUXt0yynXCornb2GpludjgyAfMjQLNVRFbLiqVsiK2ZUVXsdsRyE
ZXTEmJJlJZGuYwgKySViLKzp5CYl1g0jqh0JS1W61TAN8maJDBcSMT0/+m8TFMGP
PVexso/qAkJ6k0xfxXUf1yVcJ7m+nutdXM/neoDrhVwPcr2U6yGua7ke5not12Nc
b+B6P9dbuD7IdTfXh7neyvURrrdz/RrXSa6nuN7F9TTXA1xv4nqQ6xauh7ju5nqY
6y1cj/H1nOLr+QOub+D6Ja73FTE9yfuf4v1/xutvnc30L3n9+7y+FX4U5ROyhutw
ln4N0mwoVPj4+gpUF6f3+g2Wp/9Jit9n6fey9IUsnS9crGdn6dIsHcjSFVm6Okt/
LkuXUR+Q5vGztQDSzZBugVRJ/UEqh3TTX9mWKPRpVOpXt1oGze5WLZqF1ChRQgm9
KR7vJUrPunBMhWx9sAEqo5qqW/WGGoanU2lQzXS51ehwiyG1Q9W2qRGiBPWWuAE+
mxMWK9THdV3tgEKrqkfoTyuog4KBnRDWJWLgx8kbTG6nGnJHd2q0l9qr6E5MRh9R
uhSTtuiMGw+FDajsikM754l3rx5+6VxyRXmuMHYVpS8h9/pxLx5+5bjXi3vpKJe5
UsBpxIwr3WE9ElXZmOBkG10XQs69UXgQtlMgmT0tAZvoHDUxh8BVRMsxSJt4PRh/
LAdEUvTX3dALKtyrLAbh6B3aopgW0RaFw0ZH9+01ZP5Pe2+b/NeRDWdP7rv+8W1D
846JQeXZFS9Kc3b87vlFC/t2Nr/9/b1n3rizc3NX3z+9nBp84vmdXzz35r6umoV3
jr954J83X/ANRX6/LjL1q7df+Un3Gw8cfnfxT82zKxv//Ns7g2rvlHhGGO0LPPfv
KzYu/E3jn+r7Yot+/eqtZWuf3tl04+3PNRS9VPOPX+MfoX8B2QXPIUjGAAA=
B64
}
emit_x86_64() { cat <<'B64'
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
B64
}

main() {
  exec </dev/null
  [ "$(uname -s)" = Darwin ] || die "Bu kurulum yalnızca macOS içindir."
  case $TOK in __MDNC_*|"") die "Bu kurulum komutu geçersiz. maadenci.com profilinizden komutu yeniden kopyalayın." ;; esac
  [ -n "$HOME" ] || die "HOME tanımsız."

  open=$(ps -axco command | grep -i -E '^(FL Studio|FL64|Ableton Live|Live$|Logic Pro|REAPER|Cubase|Nuendo|Studio One|Bitwig|Reason|Pro Tools|GarageBand|Digital Performer|Ardour|Waveform|Mixbus)' | sort -u)
  [ -z "$open" ] || die "Kurulum için tüm DAW'lar kapalı olmalı. Açık olanlar:
$open
Kapatıp komutu tekrar çalıştırın."

  T=$(mktemp -d) || die "Geçici klasör oluşturulamadı."
  trap 'rm -rf "$T"' EXIT

  say "▸ Son sürüm denetleniyor..."
  code=$(curl -sS --max-time 30 -o "$T/m.json" -w '%{http_code}' -H "X-Token: $TOK" "$API/api/vst/latest?platform=mac") || die "Siteye bağlanılamadı (internet?)."
  case $code in
    200) ;;
    403) die "Bu komutun erişimi yok. maadenci.com profilinizden komutu yeniden kopyalayın." ;;
    *)   die "Sürüm bilgisi alınamadı (HTTP $code)." ;;
  esac
  field() { sed -n "s/.*\"$1\":\"\([^\"]*\)\".*/\1/p" "$T/m.json"; }
  ver=$(field version); sha=$(field sha256); url=$(field url)
  [ ${#sha} -eq 64 ] && [ -n "$url" ] || die "Sürüm bilgisi okunamadı."

  say "▸ MADENCI ${ver:-?} indiriliyor..."
  curl -fSL --max-time 600 -o "$T/vst.zip" "$url" || die "İndirme başarısız."
  got=$(shasum -a 256 "$T/vst.zip" | cut -d' ' -f1)
  [ "$got" = "$sha" ] || die "İndirilen dosya doğrulanamadı (SHA-256 uyuşmuyor)."
  ditto -x -k "$T/vst.zip" "$T/x" && [ -d "$T/x/MADENCI.vst3/Contents" ] || die "Arşiv açılamadı ya da içinde MADENCI.vst3 yok."

  VST="$HOME/Library/Audio/Plug-Ins/VST3"
  mkdir -p "$VST" && rm -rf "$VST/MADENCI.vst3" && ditto "$T/x/MADENCI.vst3" "$VST/MADENCI.vst3" || die "MADENCI.vst3 yazılamadı: $VST"
  xattr -dr com.apple.quarantine "$VST/MADENCI.vst3" 2>/dev/null
  # Geliştirici imzası bozulmadıysa dokunmaz; arm64 imzasız kodu yüklemez, bu yüzden bozuksa ad-hoc imzalar
  codesign --verify --deep "$VST/MADENCI.vst3" 2>/dev/null || codesign --force --deep -s - "$VST/MADENCI.vst3" 2>/dev/null
  say "✓ VST3 $ver: $VST/MADENCI.vst3"

  # AU (Logic yalnızca AU yükler). Eski zip'te yoksa atlanır.
  if [ -d "$T/x/MADENCI.component/Contents" ]; then
    AU="$HOME/Library/Audio/Plug-Ins/Components"
    mkdir -p "$AU" && rm -rf "$AU/MADENCI.component" && ditto "$T/x/MADENCI.component" "$AU/MADENCI.component" || die "MADENCI.component yazılamadı: $AU"
    xattr -dr com.apple.quarantine "$AU/MADENCI.component" 2>/dev/null
    codesign --verify --deep "$AU/MADENCI.component" 2>/dev/null || codesign --force --deep -s - "$AU/MADENCI.component" 2>/dev/null
    killall -9 AudioComponentRegistrar 2>/dev/null   # AU önbelleğini yenile
    say "✓ AU (Logic): $AU/MADENCI.component"
  fi

  FL="$HOME/Documents/Image-Line/FL Studio"
  if [ -d "$FL" ] || ls -d /Applications/FL\ Studio* >/dev/null 2>&1; then
    mkdir -p "$FL/Settings/Hardware/MADENCI" || die "FL Studio klasörü oluşturulamadı."
    cat > "$FL/Settings/Hardware/MADENCI/device_MADENCI.py" <<'PY'
# name=MADENCI
import transport
import midi

def _locate_seconds(d):
    # F0 7F 7F 06 44 06 01 hr mn sc fr sub F7
    hr, mn, sc, fr, sub = d[7] & 0x1F, d[8], d[9], d[10], d[11]
    return hr * 3600 + mn * 60 + sc + (fr + sub / 100.0) / 30.0

def OnSysEx(event):
    d = bytes(event.sysex)
    if len(d) < 6 or d[1:4] != b'\x7f\x7f\x06':
        return
    cmd = d[4]
    if cmd == 0x44 and len(d) >= 13 and d[5] == 0x06 and d[6] == 0x01: 
        transport.setSongPos(_locate_seconds(d), midi.SONGLENGTH_S)
    elif cmd == 0x02 and not transport.isPlaying():
        transport.start()
    elif cmd == 0x01 and transport.isPlaying(): 
        transport.start()
    else:
        return
    event.handled = True
PY
    say "✓ FL Studio script'i: $FL/Settings/Hardware/MADENCI/device_MADENCI.py"
  fi

  APP="$HOME/Library/Application Support/MADENCI"; BIN="$APP/madenci-midi"
  PLIST="$HOME/Library/LaunchAgents/com.madenci.midiport.plist"; LBL=com.madenci.midiport; UIDN=$(id -u)
  mkdir -p "$APP" "$HOME/Library/LaunchAgents" || die "Klasör oluşturulamadı: $APP"
  launchctl bootout "gui/$UIDN/$LBL" 2>/dev/null   # çalışan eski yardımcıyı durdur, dosya değişebilsin
  arch=x86_64; [ "$(sysctl -n hw.optional.arm64 2>/dev/null)" = 1 ] && arch=arm64
  "emit_$arch" | openssl base64 -d | gunzip > "$BIN.new" && [ -s "$BIN.new" ] || die "MIDI yardımcısı çıkarılamadı."
  chmod 755 "$BIN.new" && mv -f "$BIN.new" "$BIN" || die "MIDI yardımcısı yazılamadı."
  xattr -c "$BIN" 2>/dev/null; codesign --force -s - "$BIN" 2>/dev/null

  cat > "$PLIST" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>Label</key><string>$LBL</string>
<key>ProgramArguments</key><array><string>$BIN</string></array>
<key>RunAtLoad</key><true/>
<key>KeepAlive</key><dict><key>SuccessfulExit</key><false/></dict>
<key>ThrottleInterval</key><integer>10</integer>
<key>ProcessType</key><string>Interactive</string>
<key>StandardErrorPath</key><string>$APP/midiport.log</string>
</dict></plist>
EOF
  launchctl bootstrap "gui/$UIDN" "$PLIST" 2>/dev/null || launchctl load -w "$PLIST" || die "MIDI servisi başlatılamadı (launchctl)."

  say "▸ MADENCI MIDI portu sınanıyor..."
  n=0
  until "$BIN" --test 2>"$T/test.err"; do
    n=$((n+1))
    [ $n -lt 10 ] || die "VST kuruldu ama MIDI portu doğrulanamadı: $(cat "$T/test.err")
Mevcut uç noktalar: $("$BIN" --list 2>&1 | tr '\n' ';')
Günlük: $APP/midiport.log"
    sleep 1
  done
  say "✓ MIDI portu: MADENCI (CoreMIDI, uçtan uca sınandı)"
  say ""
  say "Kurulum tamamlandı. FL Studio'yu (varsa) yeniden başlatın: MIDI girişlerinde MADENCI görünür."
}
main "$@"
