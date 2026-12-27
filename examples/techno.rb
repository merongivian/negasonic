# A driving beat with an acid bass. Try changing the filter's freq while it plays.
bpm 130

with_instrument(:drums, synth: :drums, fx: :compressor, volume: 140) do
  4.times { play :kick }
  cycle { 4.times { play :rest, :open_hat } }
  cycle(humanize: true, probability: 0.7) { 16.times { play :hat } }
  cycle(every: 2) { play :rest, :snare, :rest, :snare }
end

acid = fx do
  distortion power: 60
  filter freq: 1200, resonance: 900
  echo wet: 50
end

with_instrument(:acid, synth: synth(:analog, waveform: 1), fx: acid, volume: 120) do
  cycle(expand: 2, sustain: 0.4) do
    play :a1, :a1, :a2, :a1
    play :c2, :a1, :g2, :rest
    play :a1, :a2, :a1, :e2
    play :g1, :rest, :a2, :g2
  end
end

with_instrument(:stab, synth: :fm, fx: :reverb, volume: 45) do
  chord(:a3, :minor7).each do |note|
    cycle(every: 2, sustain: 0.3) { play :rest, note, :rest, :rest, note, :rest, :rest, :rest }
  end
end
