---
name: ruby-conventions
description: Use when creating or modifying any Ruby file in this project outside test/, before writing the code
---

# Ruby conventions

The code follows the community Ruby style guide, checked by RuboCop (`.rubocop.yml`). RuboCop catches
formatting. These are the rules it can't check.

## Core principles

1. **Test first.** Write a failing test, then the code. This includes removals and refactors.
2. **Objects over helpers.** Behavior belongs to the object that has the data. No module of loose functions, no bare hashes or arrays with positional meaning passed between classes.
3. **Tell, don't ask.** `synth.sunvox_note(:c4)`, not `offsets[synth.name] + 60`.
4. **One class per file,** named after the class, with a comment saying what it is for.
5. **Small methods.** One job each, at one level of detail.
6. **Plain names.** Say what it is. Use SunVox's own words for SunVox's things.

## This project

- `lib/` runs inside a browser: no gems, no threads, no files, no network, no JavaScript. It returns plain messages, and `browser/` carries them out.
- `lib/negasonic.rb` lists every file in load order. What a song can use goes in `lib/negasonic/dsl/`, what reads the text of a song in `lib/negasonic/code/`, what SunVox offers in `lib/negasonic/sunvox/`, the synths and effects that a song has loaded in `lib/negasonic/studio/`, what the page shows around the code in `lib/negasonic/editor/`, everything else in `lib/negasonic/`. Add new files there, after what they depend on.
- `catalog.rb` is generated. Change `browser/tools/generate_catalog.cjs` and run it.
- Mistakes in a song raise `SongError` with a message a musician can act on. Never let the old song stop.

## Quick reference

| Do | Don't |
|----|-------|
| `EFFECTS.fetch(:reverb).with({ wet: 80 })` | `EFFECTS[:reverb][1][:wet]` |
| A subclass for a kind that behaves differently (`DrumSynth`) | `if name == :drum_synth` |
| Guard clauses | Nested `if`s |
| Endless methods for one short expression | Endless methods that wrap or chain several steps |
| Fix the design when a Metrics cop complains | `rubocop:disable`, or loosening `.rubocop.yml` |

Before finishing: `bundle exec rake` (tests and RuboCop) must pass.
