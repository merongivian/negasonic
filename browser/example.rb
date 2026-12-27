# Change something and press Cmd+Enter. It switches on the next bar.
bpm 124

with_instrument(:drums, synth: :drum_synth, volume: 150) do
  4.times { play :kick }

  cycle do
    4.times { play :rest, :hat }
  end

  cycle do
    play :rest
    play :snare
    play :rest
    play :snare
  end
end

space = fx do
  filter freq: 1800, resonance: 500
  echo wet: 70
  reverb wet: 50
end

with_instrument(:bass, synth: :analog, fx: :distortion, volume: 60) do
  play :e2, :e2
  play :g2
  play :e2, :b2
  play :a2
end

with_instrument(:lead, synth: synth(:fm, m_volume: 90), fx: space, volume: 60) do
  cycle(expand: 2, sustain: 0.3, humanize: true) do
    play scale(:e4, :minor_pentatonic)
    play scale(:e4, :minor_pentatonic).reverse
  end
end
