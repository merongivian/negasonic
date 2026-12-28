# Change something and press Cmd+Enter. It switches on the next bar.
bpm 124

with_synth :drums, volume: 150 do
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

with_fx :distortion, volume: 77 do
  with_synth :analog do
    play :e2, :e2
    play :g2
    play :e2, :b2
    play :a2
  end
end

# The sound goes from the inside out: synth, filter, echo, reverb.
with_fx :reverb, wet: 50 do
  with_fx :echo, wet: 70 do
    with_fx :filter, freq: 1800, resonance: 500 do
      with_synth :fm, m_volume: 90, volume: 60 do
        cycle(expand: 2, sustain: 0.3, humanize: true) do
          play scale(:e4, :minor_pentatonic)
          play scale(:e4, :minor_pentatonic).reverse
        end
      end
    end
  end
end
