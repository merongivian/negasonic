#!/bin/sh
# Negasonic and mruby 4.1.1 as one WebAssembly file: build.sh OUTPUT.mjs
# It needs Emscripten, and mruby's folder in MRUBY: git clone --branch 4.1.1 https://github.com/mruby/mruby
set -e
cd "$(dirname "$0")/.."
here=$(pwd)
made=$(mktemp -d)
{ cat mruby/compat.rb
  sed -n 's/^require_relative "\(.*\)"$/\1/p' lib/negasonic.rb | while read -r file; do
    case $file in negasonic/code/song_text|negasonic/code/nodes|negasonic/code/places|negasonic/code/sliders|negasonic/code/lost_changes) continue;; esac
    grep -v '^require ' "lib/$file.rb"
  done
  cat mruby/after.rb; } > "$made/negasonic.rb"
(cd "$MRUBY" && MRUBY_CONFIG="$here/mruby/config.rb" rake -m)
"$MRUBY/bin/mrbc" -g -Bnegasonic_code -o "$made/negasonic.c" "$made/negasonic.rb"
emcc -O2 -fwasm-exceptions -sSUPPORT_LONGJMP=wasm -DMRB_INT64 -DMRB_UTF8_STRING -DMRB_NO_BOXING \
  -I"$MRUBY/include" -I"$MRUBY/build/web/include" mruby/host.c "$made/negasonic.c" "$MRUBY/build/web/lib/libmruby.a" \
  -o "$1" -sMODULARIZE -sEXPORT_ES6 -sALLOW_MEMORY_GROWTH -sSTACK_SIZE=8MB -sEXPORTED_RUNTIME_METHODS=ccall
