# Synthwave, using every feature of Negasonic.
# Change something and press Cmd+Enter. It switches on the next bar.
bpm 100

# DRUMS. with_fx sends everything inside it through an effect. The sound goes from the inside out:
# here, from the drums to the compressor, and then to the eq.
# Every `play` takes an equal share of the bar, and notes in one `play` split that share.
with_fx :eq do
  with_fx :compressor, volume: 333 do
    with_synth :drums do
      4.times { play :kick }

      # Cycles play at the same time as each other.
      cycle do
        play :rest
        play :snare
        play :rest
        play :snare
      end

      # probability: how often each note plays. humanize: a little uneven, like a person.
      cycle(probability: 0.9, humanize: true) do
        8.times { play :rest, :hat }
      end

      # every: plays only one bar in 2.
      cycle(every: 2) { play :rest, :rest, :rest, :rest, :rest, :rest, :rest, :open_hat }

      # expand: stretches the cycle, here over 4 bars. The toms lead into the next four.
      cycle(expand: 4) do
        3.times { play :rest }
        play :rest, :rest, :rest, :rest, :rest, :rest, :tom, :tom
      end
    end
  end
end

# An effect's settings go after its name. So do a synth's, and `volume` is in percent there.
with_fx :dc_blocker do
  with_fx :pitch_shifter, pitch: -60 do # half an octave down
    with_synth :kicker, volume: 150 do
      cycle(every: 4) { play :a1, :rest, :rest, :rest }
    end
  end
end

# BASS
with_fx :filter, freq: 700, resonance: 100 do
  with_fx :distortion, power: 20 do
    with_synth :analog, waveform: 1 do
      # sustain: how much of its share each note sounds for.
      cycle(expand: 4, sustain: 0.7) do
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

# For notes at the same time, give each one its own cycle.
with_fx :amplifier, stereo_width: 200 do
  with_fx :reverb, wet: 60, room_size: 40 do
    with_fx :lfo, freq: 20, type: 1, amplitude: 60 do
      with_fx :flanger, wet: 50 do
        with_synth :generator, attack: 40, release: 60, volume: 30 do
          3.times do |voice|
            cycle(expand: 4, sustain: 0.9) { chords.each { |notes| play notes[voice] } }
          end
        end
      end
    end
  end
end

# ARPEGGIO. At 100 bpm a beat lasts 600 milliseconds, so these echoes land on the beat.
with_fx :delay, wet: 90, delay_unit: 1, delay_multiplier: 3, delay_l: 100, delay_r: 200 do
  with_fx :filter_pro, freq: 4000 do
    with_synth :fmx, volume: 45 do
      cycle(expand: 4, sustain: 0.4) do
        chords.each do |notes|
          up = [*notes, notes.first + 12]
          2.times { play up, up.reverse }
        end
      end
    end
  end
end

# CHOIR. chord_degree builds a chord on a step of a scale.
with_fx :vocal_filter do
  with_synth :spectra_voice, volume: 280 do
    cycle(expand: 4, sustain: 0.9) do
      %w[I VI III VII].each { |step| play chord_degree(step, :a3, :minor, 3)[1] }
    end
  end
end

# MELODY. One bar on each line. It plays for 4 bars and rests for 4.
with_fx :echo, wet: 60, delay: 154 do # one beat, in 256ths of a second
  with_fx :vibrato, amplitude: 3, freq: 200 do
    with_fx :wave_shaper, mix: 40, output_volume: 205 do
      with_synth :fm, m_volume: 70, c_release: 120 do
        cycle(expand: 4, every: 2, sustain: 0.9) do
          play :a4, :rest, :c5, :rest, :e5, :rest, :d5, :c5
          play :c5, :rest, :a4, :rest, :rest, :rest, :c5, :d5
          play :e5, :rest, :d5, :rest, :c5, :rest, :g4, :rest
          play :d5, :rest, :b4, :rest, :g4, :rest, :rest, :rest
        end
      end
    end
  end
end

# Outside with_synth, the analog synth plays. scale is a list of notes: here, a run back to the start.
cycle(expand: 8, sustain: 0.6) do
  7.times { play :rest }
  play scale(:g3, :mixolydian, num_octaves: 2), :rest
end
