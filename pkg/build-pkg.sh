#!/bin/bash
# macOS'ta çalışır. SIGN="Developer ID Installer: ..." verilirse imzalar.
set -e
cd "$(dirname "$0")"; mkdir -p ../dist
T=$(mktemp -d)
chmod +x scripts/postinstall   # Windows'tan commit'lenince çalıştırma izni kaybolur
pkgbuild --nopayload --scripts scripts --identifier com.madenci.pkg --version 1.0 "$T/component.pkg"
productbuild --distribution distribution.xml --resources resources --package-path "$T" ${SIGN:+--sign "$SIGN"} ../dist/MADENCI.pkg
