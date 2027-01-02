# Synthwave, using every feature of Negasonic.
# Change something and press Cmd+Enter. It changes right away.
bpm 100

# DRUMS. fx sends everything inside it through effects. The last effect comes first: here, the
# drums go to the compressor, and then to the eq. The eq keeps its usual settings.
# Every `play` takes an equal share of the bar, and notes in one `play` split that share. A list splits its
# own share again.
fx :eq, compressor: { volume: 333 } do
  synth :drums do
    4.times { play :kick }

    # Cycles play at the same time as each other.
    cycle do
      play :rest
      play :snare
      play :rest
      play :snare
    end

    # maybe: how often each note plays.
    cycle(maybe: 0.9) do
      8.times { play :rest, :hat }
    end

    # every: plays only one bar in 2. alternate: its notes take turns, one each time that it plays.
    cycle { every(cycle: 2) { play :rest, :rest, :rest, [:rest, alternate(:open_hat, :snare)] } }

    # choose: one of its notes at random. In a block, each line is one of them: here, two hats or nothing.
    cycle do
      every cycle: 2 do
        play :rest
        choose do
          play :rest, :hat, :hat
          play :rest
        end
      end
    end

    # steps: a pattern of 3 that doesn't fit in the cycle. The next cycle carries on where it stopped.
    cycle(maybe: 0.5) { play steps(:hat, :rest, :rest, of: 16) }

    # expand: makes its notes last longer, here 4 bars. The toms lead into the next four.
    # maybe can also be for one note: the second tom plays half of the times.
    cycle { play(:rest, :rest, :rest, [:rest, :rest, :rest, [:tom, maybe(:tom)]]).expand(4) }
  end
end

# A synth's settings go after its name. `volume` is in percent.
fx :dc_blocker, pitch_shifter: { pitch: -60 } do # half an octave down
  synth :kicker, volume: 150 do
    every(cycle: 4) { play :a1, :rest, :rest, :rest }
  end
end

# BASS
fx filter: { freq: 700, resonance: 100 }, distortion: { power: 20 } do
  synth :analog, waveform: :saw do
    # sustain: how much of its share each note sounds for. punchcard: shows the notes under the cycle.
    cycle(sustain: 0.7, punchcard: true) do
      expand(4) do
        # It's all Ruby, so lists and loops work. Notes can be MIDI numbers, and 12 more is an octave up.
        [33, 29, 36, 31].each do |root|
          4.times { play root, root + 12 }
        end
      end
    end
  end
end

# CHORDS. invert moves the lowest notes up, so the hands move less between chords.
chords = [
  chord(:a3, :minor),
  chord(:f3, :major, invert: 1),
  chord(:c3, :major, invert: 2),
  chord(:g3, :major)
]

# stack: its notes play at the same time. The * takes them out of the list, which would play them one by one.
fx amplifier: { stereo_width: 200 },
   reverb: { wet: 60, room_size: 40 },
   lfo: { freq: 20, type: :panning, amplitude: 60 },
   flanger: { wet: 50 } do
  synth :generator, attack: 40, release: 60, volume: 30 do
    cycle(sustain: 0.9) { expand(4) { chords.each { |notes| play stack(*notes) } } }
  end
end

# ARPEGGIO. At 100 bpm a beat lasts 600 milliseconds, so these echoes land on the beat.
fx delay: { wet: 90, delay_unit: :ms, delay_multiplier: 3, delay_l: 100, delay_r: 200 },
   filter_pro: { freq: 4000 } do
  synth :fmx, volume: 45 do
    cycle(sustain: 0.4) do
      expand(4) do
        chords.each do |notes|
          up = [*notes, notes.first + 12]
          2.times { play up, up.reverse }
        end
      end
    end
  end
end

# CHOIR. For one effect, its name is enough. chord_degree builds a chord on a step of a scale.
fx :vocal_filter do
  synth :spectra_voice, volume: 280 do
    cycle(sustain: 0.9) do
      expand(4) do
        %w[I VI III VII].each { |step| play chord_degree(step, :a3, :minor, 3)[1] }
      end
    end
  end
end

# MELODY. One bar on each line. It plays for 4 bars and rests for 4.
# :r is short for :rest, and :h for :hold, which keeps the last note going.
fx echo: { wet: 60, delay: 154 }, # one beat, in 256ths of a second
   vibrato: { amplitude: 3, freq: 200 },
   wave_shaper: { mix: 40, output_volume: 205 } do
  synth :fm, m_volume: 70, c_release: 120 do
    cycle(sustain: 0.9) do
      expand(4).every(cycle: 2) do
        play :a4, :r, :c5, :r, :e5, :r, :d5, :c5
        play :c5, :r, :a4, :h, :h, :r, :c5, :d5
        play :e5, :r, :d5, :r, :c5, :r, :g4, :r
        play :d5, :r, :b4, :r, :g4, :h, :h, :r
      end
    end
  end
end

# POSITIONS. In a scale block, numbers are places in the scale. up moves along it, and plus by semitones.
synth :fm, volume: 40 do
  scale :a3, :minor do
    every(cycle: 4) { play(1, 3, [5, 8], -1).up(2) }
  end
end

# Outside synth, the analog synth plays. scale is a list of notes: here, a run back to the start.
# The * takes the notes out of the list, so that all 16 are equal.
cycle(sustain: 0.6) do
  expand(8) do
    7.times { play :rest }
    play(*scale(:g3, :mixolydian, num_octaves: 2), :rest)
  end
end
