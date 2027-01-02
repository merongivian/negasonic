# Negasonic in mruby, a trial

It gives the same as CRuby in 999 of 1017 test songs: the messages for SunVox, the highlighted code, the sliders, the
punchcard and the mistakes. 12 others are mistakes with slightly other words or
another line, and 6 only highlight other pieces.

- `compat.rb`: what Negasonic uses of Ruby and mruby doesn't have. It also makes Ruby's own syntax tree from Prism's.
- `tree.c`: gives a song's syntax tree, from the Prism inside mruby, and which call of the song each `play` comes from.
  It also stops endless loops.
- `random.c`, `random.rb`: the same random numbers as Ruby, for each seed.
- `did_you_mean.rb`: mistakes with their "Did you mean?". The part that compares words is Ruby's own.
- `after.rb`: the few parts of Negasonic that work in another way.
- `hash_in_list.patch`: in mruby 4.1.1, `[a: 1]` is `[]`. `build.sh` applies it.
- `page.rb`: what the page needs besides Negasonic, such as JSON.
- `host.c`, `config.rb`, `build.sh`: make the WebAssembly file, with mruby 4.1.1 and Emscripten 4.0.14.

The comparison fixed the first seed of each song, the same in both.

To open the page with it: `MRUBY=... sh mruby/build.sh browser/ruby.mjs`, and then serve this folder.
