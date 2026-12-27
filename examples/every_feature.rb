# Every feature of Negasonic, in one song.
# Change something and press Cmd+Enter. It switches on the next bar.
bpm 100

# DRUMS. fx takes a list of effects: %i[a b] is a short way to write [:a, :b].
# Every `play` takes an equal share of the bar, and notes in one `play` split that share.
with_instrument(:drums, synth: :drums, fx: %i[compressor eq], volume: 130) do
  play :kick
  play :rest, :kick
  play :kick
  play :rest

  # Cycles play at the same time as each other.
  cycle do
    play :rest
    play :snare
    play :rest
    play :snare
  end

  # probability: how often each note plays. humanize: a little uneven, like a person.
  cycle(probability: 0.8, humanize: true) do
    8.times { play :hat, :hat }
  end

  # every: plays only one bar in 2, or one in 4.
  cycle(every: 2) { play :rest, :rest, :rest, :open_hat }
  cycle(every: 4) do
    3.times { play :rest }
    play :tom, :tom, :tom
  end
end

# One effect can be just its name.
with_instrument(:boom, synth: :kicker, fx: :dc_blocker, volume: 130) do
  cycle(every: 4) { play :a1, :rest, :rest, :rest }
end

# BASS. synth(...) changes the synth's own settings, and fx { ... } the effects'.
bass = synth(:analog, waveform: 2, release: 20)
dirt = fx do
  distortion power: 40
  filter freq: 900, resonance: 400
end

with_instrument(:bass, synth: bass, fx: dirt, volume: 60) do
  # expand: stretches the cycle over 4 bars. sustain: how much of its share each note sounds for.
  cycle(expand: 4, sustain: 0.8) do
    # It's all Ruby, so lists and loops work.
    %i[a1 f1 c2 g1].each { |root| play root, :rest, root, root }
  end
end

# CHORDS. For notes at the same time, give each one its own cycle.
chords = [chord(:a3, :minor), chord(:f3, :major), chord(:c4, :major), chord(:g3, :major)]

shimmer = fx do
  flanger wet: 90
  vibrato amplitude: 6, freq: 200
  lfo freq: 30, type: 1, amplitude: 120
  reverb wet: 90, room_size: 60
end

with_instrument(:pad, synth: synth(:generator, attack: 200, release: 300), fx: shimmer, volume: 28) do
  3.times do |voice|
    cycle(expand: 4, sustain: 0.9) { chords.each { |notes| play notes[voice] } }
  end
end

# More ways to make chords: seventh chords, more octaves, inversions, and steps of a scale.
bounce = fx do
  filter_pro freq: 3000
  delay wet: 90
end

with_instrument(:arpeggio, synth: :fmx, fx: bounce, volume: 50) do
  cycle(expand: 4) do
    play chord(:a3, :minor7, num_octaves: 2)
    play chord(:f3, :maj7, num_octaves: 2)
    play chord(:c4, :major, invert: 1), chord(:c4, :major)
    play chord_degree(:vii, :a3, :minor, 4), chord_degree("VII", :a3, :minor, 4).reverse
  end
end

voices = fx do
  vocal_filter vowel: 60
  amplifier stereo_width: 200
end

with_instrument(:choir, synth: :spectra_voice, fx: voices, volume: 60) do
  cycle(expand: 8, sustain: 0.9) { play :e4, :c4, :g4, :d4 }
end

# MELODY. Scales are lists of notes: turn them around, shuffle them, or take a few.
notes = scale(:a4, :minor_pentatonic)

space = fx do
  wave_shaper mix: 60
  pitch_shifter pitch: 120 # an octave up
  echo wet: 80
end

with_instrument(:lead, synth: synth(:fm, m_volume: 90, c_release: 200), fx: space, volume: 75) do
  cycle(expand: 4, every: 2, sustain: 0.4, humanize: true) do
    play notes.first(4)
    play notes.reverse.first(3), :rest
    play notes.sample(4)
    play scale(:a3, :minor_pentatonic, num_octaves: 2).last(4).reverse
  end
end

# Outside an instrument, the analog synth plays. Notes can also be MIDI numbers or text, and 0 is a rest.
cycle(every: 8, sustain: 0.1) { play 81, 0, "E5", 0 }
