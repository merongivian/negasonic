# Negasonic in mruby, a trial

It plays 979 of 1013 test songs exactly as CRuby does, with the same messages for SunVox. Of the others, 23 are
mistakes with other words, 8 are mistakes of sliders, and 3 sound different and aren't understood yet.

- `compat.rb`: what Negasonic uses of Ruby and mruby doesn't have.
- `after.rb`: replaces what reads a song's text, so there is no highlighting, no sliders, and no "did you mean".
  Nothing stops an endless loop either.
- `host.c`, `config.rb`, `build.sh`: make the WebAssembly file, with mruby 4.1.1 and Emscripten 4.0.14.

The comparison used the same simple random numbers in both, because mruby's own are others than Ruby's, and only
take small seeds.
