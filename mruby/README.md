# Negasonic in mruby

The page runs Negasonic in mruby, because it is much smaller than CRuby. The tests run in CRuby.

It must give the same as CRuby: the messages for SunVox, the highlighted code, the sliders, the punchcard and the
mistakes. `bundle exec rake mruby` checks it with every song in the tests and with the lines in
`test/mruby/ruby_lines.txt`, and GitHub doesn't publish the page if it fails. `test/mruby/different.json` has the 16
songs where we accept a difference.

- `compat.rb`: what Negasonic uses of Ruby and mruby doesn't have. It also makes Ruby's own syntax tree from Prism's.
- `tree.c`: gives a song's syntax tree, from the Prism inside mruby, and which call of the song each `play` comes from.
  It also stops endless loops.
- `random.c`, `random.rb`: the same random numbers as Ruby, for each seed.
- `did_you_mean.rb`: mistakes with their "Did you mean?". The part that compares words is Ruby's own.
- `after.rb`: the few parts of Negasonic that work in another way.
- `fixes.patch`: mistakes of mruby 4.1.1 that its newest code doesn't have: `[a: 1]` is `[]`, `*` and `**` get lost in
  a block inside a block, `in [[Integer, *] => list]` gives another list, and fractions can't have many digits.
  `build.sh` applies it, and stops if it doesn't fit.
- `page.rb`: what the page needs besides Negasonic, such as JSON.
- `host.c`, `config.rb`, `build.sh`: make the WebAssembly file, with mruby 4.1.1 and Emscripten 4.0.14.

GitHub builds it: see `.github/workflows/main.yml`. To do it on your computer, install Emscripten, and then:

    $ git clone --branch 4.1.1 https://github.com/mruby/mruby ../mruby
    $ MRUBY=$(pwd)/../mruby sh mruby/build.sh browser/ruby.mjs
    $ bundle exec rake mruby

To update mruby, change its version here and in `.github/workflows/main.yml`, delete `fixes.patch` and its lines in
`build.sh` if the new one has the fixes, and run these again. `tree.c` uses Prism, which changes between versions.
