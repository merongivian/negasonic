# Change something and press Ctrl+Enter. It switches right away.
bpm 124

synth :drums, volume: 150 do
  4.times { play :kick }

  cycle do
    4.times { play :rest, :hat }
  end

  cycle do
    play :rest, :snare, :rest, :snare
  end
end

fx :distortion, volume: 77 do
  synth :analog do
    play [:e2, :e2], :g2, [:e2, :b2], :a2 # a list splits its own beat
  end
end

# The last effect comes first: the synth goes to the filter, then the echo, then the reverb.
fx reverb: { wet: 50 }, echo: { wet: 70 }, filter: { freq: 1800, resonance: 500 } do
  synth :fm, m_volume: 90, volume: 60 do
    cycle(sustain: 0.3, humanize: true) do
      expand(2) do
        play scale(:e4, :minor_pentatonic)
        play scale(:e4, :minor_pentatonic).reverse
      end
    end
  end
end
