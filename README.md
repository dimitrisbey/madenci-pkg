# MADENCI macOS kurulumu

## Akış
- Profil sayfası → "Mac Kurulum Komutunu Kopyala" → Terminal'e yapıştır: `curl -fsSL ".../api/mac-installer?t=<jeton>" | bash`
- Worker R2'deki `installer/install-mac.sh` içine kullanıcının jetonunu gömer (Windows exe sonundaki `MDNC1` jetonuyla aynı HMAC).
- Betik: DAW açık mı → `/api/vst/latest?platform=mac` (X-Token) → zip indir + SHA-256 → `~/Library/Audio/Plug-Ins/VST3/MADENCI.vst3` → FL varsa `~/Documents/Image-Line/FL Studio/Settings/Hardware/MADENCI/device_MADENCI.py` → `madenci-midi` LaunchAgent → `--test`.
- Komut yöntemi bilerek: tarayıcıdan inen dosyada Gatekeeper + çalıştırma izni (+x) sorunu var, `curl` ile yok. sudo gerekmez.

## MIDI portu
- `madenci-midi` (C, CoreMIDI): "MADENCI" **destination** açar, gelen her şeyi "MADENCI" **source**'tan geri verir. IAC Driver kullanılmadı: bus kodla açılamıyor.
- Eklenti (binary'den okundu) adında "MADENCI" geçen CoreMIDI hedefe yazar; DAW kaynağı MIDI girişi olarak görür.
- LaunchAgent `com.madenci.midiport`: oturum açılınca başlar, çökerse yeniden başlar.
- Kurulum sonunda `madenci-midi --test`: hedefe SysEx yollar, kaynaktan geri gelmesini bekler. Gelmezse kurulum hata verir.
- Elle bakmak: `~/Library/Application Support/MADENCI/madenci-midi --list` → `SRC MADENCI` + `DST MADENCI`

## R2'ye yükleme (bucket: madenci-releases)
Hazır dosyalar bu klasörde. Bir kez `npx wrangler login`, sonra bu sırayla:
```
npx wrangler r2 object put madenci-releases/vst/MADENCI-1.4.3-mac.zip --file r2/vst/MADENCI-1.4.3-mac.zip --remote
npx wrangler r2 object put madenci-releases/installer/install-mac.sh --file dist/install-mac.sh --content-type text/x-shellscript --cache-control no-cache --remote
npx wrangler r2 object put madenci-releases/vst/latest-mac.json --file r2/vst/latest-mac.json --content-type application/json --cache-control no-cache --remote
```
`latest-mac.json` en son. Sonra siteyi yayınla: `website/` içindeki `worker.js` + `profil.html` değişikliklerini projene uygula (`website/website.diff`), `npx wrangler deploy`.
Yeni sürümde: `./release-mac.sh /yol/MADENCI.vst3 1.4.4` (zipler, hash'ler, üç dosyayı yükler). Zip kökü `MADENCI.vst3/` olmalı.
Windows etkilenmez: `latest.json` ayrı, `platform` verilmezse eski davranış.
Dashboard'dan da olur: R2 → madenci-releases → Upload; anahtarlar yukarıdaki yollarla aynı olmalı.

## Yeniden derleme
`./build.sh` (pip install ziglang → arm64+x86_64 çapraz derler; Mac'te `ARM=... X86=...` ile clang ikilileri de verilebilir) → `dist/install-mac.sh`.

## Testler
- `test/shim-test.c`: yardımcının mantığı, sahte CoreMIDI ile (gcc ile derlenir).
- `test/e2e.sh`: yamalı Worker (Node) + installer, sahte macOS komutlarıyla: başarı, port açılmazsa hata, SHA bozuksa ret, Windows yolu bozulmadı.
- **Gerçek CoreMIDI/launchd ile sınanmadı** (Linux'ta macOS çalışmaz). Bu doğrulamayı installer'ın `--test` adımı kullanıcının Mac'inde yapar.

## Bilinen sınırlar
- macOS 13+ ilk kurulumda "Arka planda öğe eklendi" bildirimi gösterir (LaunchAgent).
- Jeton komut URL'sinde: shell geçmişinde kalır, paylaşılırsa VST indirilebilir (exe de aynı).
- midiserver yeniden başlarsa port oturum yeniden açılana dek kaybolabilir.
- VST3 ad-hoc imzalı. `curl` karantina işareti koymaz; kullanıcı zip'i Safari ile indirirse Gatekeeper uyarır.
- FL'de MIDI girişini etkinleştirmek + denetleyici olarak MADENCI atamak kullanıcıda kalır (Windows'ta da öyle).
- Kaldırma: `launchctl bootout gui/$(id -u)/com.madenci.midiport; rm -rf ~/Library/LaunchAgents/com.madenci.midiport.plist ~/Library/Application\ Support/MADENCI ~/Library/Audio/Plug-Ins/VST3/MADENCI.vst3`
