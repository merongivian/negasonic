#!/bin/sh
# Negasonic and mruby 4.1.1 as one WebAssembly file: build.sh OUTPUT.mjs
# It needs Emscripten, and mruby's folder in MRUBY: git clone --branch 4.1.1 https://github.com/mruby/mruby
set -e
cd "$(dirname "$0")/.."
here=$(pwd)
made=$(mktemp -d)
ruby_lib=$(ruby -e 'puts RbConfig::CONFIG["rubylibdir"]')
{ cat mruby/compat.rb mruby/random.rb mruby/did_you_mean.rb
  cat "$ruby_lib"/did_you_mean/levenshtein.rb "$ruby_lib"/did_you_mean/jaro_winkler.rb \
    "$ruby_lib"/did_you_mean/spell_checker.rb | grep -v '^require_relative '
  sed -n 's/^require_relative "\(.*\)"$/\1/p' lib/negasonic.rb | while read -r file; do
    grep -v '^require ' "lib/$file.rb"
  done
  cat mruby/after.rb mruby/page.rb; } > "$made/negasonic.rb"
if [ -z "$KEEP_MRUBY" ]; then
  patch="$here/mruby/fixes.patch"
  # Unless it's already there. If it doesn't fit, this stops.
  git -C "$MRUBY" apply --reverse --check "$patch" 2>/dev/null || git -C "$MRUBY" apply "$patch"
  (cd "$MRUBY" && MRUBY_CONFIG="$here/mruby/config.rb" rake -m)
fi
"$MRUBY/bin/mrbc" -g -Bnegasonic_code -o "$made/negasonic.c" "$made/negasonic.rb"
compiler="$MRUBY/mrbgems/mruby-compiler"
emcc -O2 -fwasm-exceptions -sSUPPORT_LONGJMP=wasm -DMRB_INT64 -DMRB_UTF8_STRING -DMRB_NO_BOXING -DMRB_USE_DEBUG_HOOK \
  -DMRC_TARGET_MRUBY -DMRC_PRISM_ARENA -DPRISM_BUILD_MINIMAL -I"$compiler/include" -I"$compiler/lib/prism/include" \
  -I"$MRUBY/build/prism/include" \
  -I"$MRUBY/include" -I"$MRUBY/build/web/include" mruby/host.c mruby/tree.c mruby/random.c "$made/negasonic.c" "$MRUBY/build/web/lib/libmruby.a" \
  -o "$1" -sMODULARIZE -sEXPORT_ES6 -sALLOW_MEMORY_GROWTH -sSTACK_SIZE=8MB -sEXPORTED_RUNTIME_METHODS=ccall
