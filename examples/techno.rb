# Techno with an acid bass. Try changing the filter's freq while it plays.
bpm 130

with_fx :compressor, volume: 358 do
  with_synth :drums do
    4.times { play :kick }
    cycle { 4.times { play :rest, :open_hat } }
    cycle { play :rest, :snare, :rest, :snare }
    cycle(humanize: true, probability: 0.6) { 16.times { play :hat } }
  end
end

# Each line is one bar of 16 short notes.
with_fx :echo, wet: 40, delay: 118 do # one beat, in 256ths of a second
  with_fx :filter, freq: 1000, resonance: 500 do
    with_fx :distortion, power: 40, volume: 141 do
      with_synth :analog, waveform: 1 do
        cycle(expand: 2, sustain: 0.6) do
          play :a1, :rest, :a1, :a2, :rest, :a1, :rest, :g1, :a1, :rest, :a2, :rest, :c2, :rest, :a1, :rest
          play :a1, :rest, :a1, :a2, :rest, :a1, :rest, :g1, :a1, :rest, :e2, :rest, :g2, :e2, :c2, :rest
        end
      end
    end
  end
end

# Short A minor chords, off the beat. Every note of the chord has its own cycle.
with_fx :reverb do
  with_synth :generator, release: 20, volume: 45 do
    chord(:a3, :minor).each do |note|
      cycle(every: 2, sustain: 0.5) { play :rest, :rest, :rest, note, :rest, :rest, note, :rest }
    end
  end
end
