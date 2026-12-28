#!/bin/sh
# Linux'ta madenci-midi yerine geçen sahte yardımcı: çalışırsa işaret dosyası koyar, --test işarete bakar
case "$1" in
  --list) echo "SRC MADENCI"; echo "DST MADENCI" ;;
  --test) [ -f "$HOME/.fakeport" ] ;;
  *) touch "$HOME/.fakeport"; sleep 120 ;;
esac
