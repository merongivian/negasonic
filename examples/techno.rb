# Techno with an acid bass. Try changing the filter's freq while it plays.
bpm 130

fx :compressor, volume: 358 do
  synth :drums do
    4.times { play :kick }
    cycle { 4.times { play :rest, :open_hat } }
    cycle { play :rest, :snare, :rest, :snare }
    cycle(humanize: true, maybe: 0.6) { 16.times { play :hat } }
  end
end

# Each line is one bar of 16 short notes.
fx echo: { wet: 40, delay: 118 }, # one beat, in 256ths of a second
   filter: { freq: 1000, resonance: 500 },
   distortion: { power: 40, volume: 141 } do
  synth :analog, waveform: :saw do
    cycle(sustain: 0.6) do
      expand(2) do
        play :a1, :rest, :a1, :a2, :rest, :a1, :rest, :g1, :a1, :rest, :a2, :rest, :c2, :rest, :a1, :rest
        play :a1, :rest, :a1, :a2, :rest, :a1, :rest, :g1, :a1, :rest, :e2, :rest, :g2, :e2, :c2, :rest
      end
    end
  end
end

# Short A minor chords, off the beat. Every note of the chord has its own cycle.
fx :reverb do
  synth :generator, release: 20, volume: 45 do
    chord(:a3, :minor).each do |note|
      every(cycle: 2) { cycle(sustain: 0.5) { play :rest, [:rest, note], :rest, [note, :rest] } }
    end
  end
end
