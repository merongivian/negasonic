# Negasonic

Live code music in your browser with Ruby.

You write a song, press Cmd+Enter, and change it while it plays. Real CRuby, compiled to WebAssembly, works out
the notes, and [SunVox](https://warmplace.ru/soft/sunvox/) makes the sound. Everything runs inside the page.

```ruby
bpm 110

with_instrument(:drums, synth: :drums) do
  4.times { play :kick }
  cycle { 4.times { play :rest, :hat } }
end

with_instrument(:keys, synth: :fm, fx: fx { lfo freq: 40; reverb wet: 80 }, volume: 60) do
  cycle(expand: 2) do
    play chord(:c, :maj7)
    play chord(:a3, :min7)
  end
end
```

**This is alpha software.** It has only been tried in Chrome.

## Running it

Any web server that serves this folder will do. For example:

    $ python3 -m http.server 8000 --bind 127.0.0.1

Then open http://localhost:8000/browser/. The page downloads Ruby, so it needs internet.

| Press | To |
| --- | --- |
| Cmd+Enter (or Ctrl+Enter) | Play the song, or switch to your changes on the next bar |
| Cmd+. (or Ctrl+.) | Stop |
| Cmd+/ (or Ctrl+/) | Comment or uncomment lines, with Ruby's `#` |

If there is a mistake in the song, the page shows it and the old song keeps playing.

## Writing songs

### Notes

```ruby
play :c4            # a note's name
play 60             # or its MIDI number
play :c4, :e4       # two notes that share the time of one
play :rest          # silence
play scale(:c, :major)
play chord(:d, :minor)
```

### Cycles

A cycle is one bar that repeats. Every `play` in it takes an equal share of the time. Cycles play at the same time
as each other.

```ruby
cycle { play :c4, :e4 }
cycle(every: 2) { play :g3 }
```

| Option | What it does |
| --- | --- |
| `expand: 2` | Stretches the cycle over 2 bars |
| `every: 3` | Plays every third time |
| `sustain: 0.5` | How much of its time each note sounds for, from 0 to 1 |
| `probability: 0.5` | The chance that each note plays, from 0 to 1 |
| `humanize: true` | Makes the timing and loudness a little uneven |

### Instruments and effects

```ruby
space = fx do
  echo wet: 70
  reverb wet: 50
end

with_instrument(:lead, synth: synth(:fm, m_volume: 90), fx: space, volume: 60) do
  play scale(:e4, :minor_pentatonic)
end
```

- **Synths:** `analog`, `drums`, `fm`, `fmx`, `generator`, `kicker`, `spectra_voice`
- **Effects:** `amplifier`, `compressor`, `dc_blocker`, `delay`, `distortion`, `echo`, `eq`, `filter`, `filter_pro`,
  `flanger`, `lfo`, `pitch_shifter`, `reverb`, `vibrato`, `vocal_filter`, `wave_shaper`
- **Drums:** `:kick`, `:tom`, `:hat`, `:open_hat`, `:snare`

Every setting, with its limits, is listed in [catalog.rb](lib/negasonic/catalog.rb).

## Coming from the first Negasonic

This is a rewrite. The first version used Opal and Tone.js, and it is still in this repository's history. The synths
and effects are different now, so old songs need changes. `part` and `pattern` don't exist yet.

## Development

    $ bundle install
    $ bundle exec rake

This runs the tests and RuboCop. It needs Node.js for the audio tests.

## License

[MIT](LICENSE.txt). The scales and chords come from [Sonic Pi](https://sonic-pi.net), and SunVox has
[its own licenses](ext/license).
