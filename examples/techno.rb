# Techno with an acid bass. Try changing the filter's freq while it plays.
bpm 130

with_instrument(:drums, synth: :drums, fx: :compressor, volume: 140) do
  4.times { play :kick }
  cycle { 4.times { play :rest, :open_hat } }
  cycle { play :rest, :snare, :rest, :snare }
  cycle(humanize: true, probability: 0.6) { 16.times { play :hat } }
end

acid = fx do
  distortion power: 40
  filter freq: 1000, resonance: 500
  echo wet: 40, delay: 118 # one beat, in 256ths of a second
end

# Each line is one bar of 16 short notes.
with_instrument(:acid, synth: synth(:analog, waveform: 1), fx: acid, volume: 110) do
  cycle(expand: 2, sustain: 0.6) do
    play :a1, :rest, :a1, :a2, :rest, :a1, :rest, :g1, :a1, :rest, :a2, :rest, :c2, :rest, :a1, :rest
    play :a1, :rest, :a1, :a2, :rest, :a1, :rest, :g1, :a1, :rest, :e2, :rest, :g2, :e2, :c2, :rest
  end
end

# Short A minor chords, off the beat. Every note of the chord has its own cycle.
with_instrument(:stab, synth: synth(:generator, release: 20), fx: :reverb, volume: 45) do
  chord(:a3, :minor).each do |note|
    cycle(every: 2, sustain: 0.5) { play :rest, :rest, :rest, note, :rest, :rest, note, :rest }
  end
end
