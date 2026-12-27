# Slow chords and random notes. It never plays the same way twice.
bpm 70

space = fx do
  delay wet: 120
  reverb wet: 140, room_size: 100
end

chords = [chord(:d3, :minor9), chord(:g3, :major), chord(:c3, :maj9), chord(:a3, :minor7)]

with_instrument(:pad, synth: synth(:generator, attack: 400, release: 500), fx: space, volume: 14) do
  4.times do |voice|
    cycle(expand: 8, sustain: 0.9) { chords.each { |notes| play notes[voice] || :rest } }
  end
end

with_instrument(:bells, synth: synth(:fm, m_volume: 60, m_freq_ratio: 3, c_release: 400), fx: space, volume: 60) do
  cycle(probability: 0.35, humanize: true, sustain: 0.2) do
    play scale(:a4, :minor_pentatonic, num_octaves: 2).sample(8)
  end
end

with_instrument(:bass, synth: :analog, fx: fx { filter freq: 400 }, volume: 100) do
  cycle(expand: 8, sustain: 0.8) { play :d2, :g1, :c2, :a1 }
end
