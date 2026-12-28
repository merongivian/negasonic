# Progress

Last updated: 2026-12-27. Repository: `merongivian/negasonic`, where it replaced the original Negasonic.

## What this is

Live coding music in the browser with Ruby. You write songs with cycles, like the original Negasonic, and with Sonic Pi's `with_synth` and `with_fx`. Real CRuby
(compiled to WebAssembly) works out the notes, and SunVox makes the sound.

```ruby
with_fx :reverb, wet: 80 do
  with_synth :fm do
    play :e2
    play :g2, :b2
  end
end
```

## Running it

From the project's main folder:

| To | Run |
|----|-----|
| Open the editor | `python3 -m http.server 8000 --bind 127.0.0.1`, then open http://localhost:8000/browser/ |
| Run the tests and RuboCop | `bundle exec rake` |
| Check it in a real Chrome, muted | `node test/browser/chrome/check.mjs` |
| Rebuild the catalog after a SunVox upgrade | `node browser/tools/generate_catalog.cjs` |

Cmd+Enter runs a song and Cmd+. stops it. The page downloads Ruby, so it needs internet.

## How it works

`lib/negasonic/` runs the song and returns messages ("play this note at this time").
`browser/main.js` passes them to `browser/audio.js`, which runs SunVox on the browser's audio thread.

| Part | Where |
|------|-------|
| What a song can call | `dsl/`: `song.rb`, `scales.rb` |
| When each note plays | `engine.rb`, `dsl/cycle.rb` |
| What is loaded in SunVox | `rack.rb` |
| SunVox's synths, effects and controls | `catalog.rb` (generated) |
| Adding the `end` of a block | `missing_end.rb` |
| What the editor suggests | `words.rb` (the words), `browser/suggestions.js` (which ones fit) |
| Which `do` goes with which `end` | `browser/blocks.js` |

## Decisions, and why

- **Web only.** The Mac version (`ffi`, `sunvox.dylib`) was removed to keep the project simple.
- **No threads.** Ruby can't use them in the browser. Notes are sent early with exact times, and SunVox plays them together. Fibers do work there, but the DSL doesn't need them.
- **SunVox follows the browser's audio clock.** Counting samples instead made the drums fall further behind after every dropout.
- **SunVox runs at 800 bpm internally.** It rounds notes to its own clock, and this keeps the rounding small. The song's tempo is separate.
- **Blocks have no names.** When a song changes, `Rack` recognizes a block by its kind and settings, and otherwise by its kind and order, so its sound isn't cut. A block that only moved into another effect is reconnected while it sounds. Measured in SunVox, that makes no click, except a very small one with a filter.
- **A cycle is one bar of four beats.** The original Negasonic's was about 3 seconds.
- **`play 60` is middle C on every synth.** SunVox's own numbering differs by up to two octaves between synths, so the catalog stores measured offsets.

## Versions

Ruby 4.1.0 (`.tool-versions`, `browser/main.js` and the GitHub workflow must match), SunVox 2.1.4,
ruby.wasm 2.11.1, CodeMirror 5.65.21 (the editor, version 5 because it needs no build step). SunVox's license requires keeping `ext/license/`.

## Rules for Claude

`.claude/` holds two conventions skills and two hooks, based on superpowers-rails. One hook refuses Ruby
edits until the conventions are read. The other runs RuboCop before Claude finishes. They only work when
Claude Code is started inside this project.

## Not done yet

- Judge the sound by ear: the drum names came from measurements.
- `phrase`, which gave each note its own length, was in the old code and has no replacement.
- `part`, `pattern` and `bpm_ramp_to` from the original Negasonic.
- Sounds computed in Ruby, in parallel, each in its own Web Worker. An experiment worked, but it isn't in the project.
- Browsers other than Chrome haven't been tried.

## The old code

The DSL, sequencer and transport from before are on `master` of `merongivian/supersonic`. The edits that were never committed are in
the git stash named "old DSL, sequencer and transport edits, before cleanup" (`git stash list`).
