# Slow chords with bells. Each bell only rings sometimes, so it never plays the same way twice.
bpm 70

space = fx do
  delay wet: 100, delay_unit: 1, delay_multiplier: 6, delay_l: 143, delay_r: 214 # 1 and 1.5 beats
  reverb wet: 100, room_size: 100
end

chords = [chord(:d3, :m7), chord(:g3, :major), chord(:c3, :maj7), chord(:a3, :minor)]

with_instrument(:pad, synth: synth(:generator, attack: 200, release: 200), fx: :reverb, volume: 20) do
  4.times do |voice|
    cycle(expand: 8, sustain: 0.8) { chords.each { |notes| play notes[voice] || :rest } }
  end
end

# The bells use the notes of the chord that is playing, one and two octaves higher.
with_instrument(:bells, synth: synth(:fm, m_volume: 30, m_freq_ratio: 2, c_release: 300), fx: space, volume: 60) do
  cycle(expand: 8, probability: 0.4, humanize: true, sustain: 0.2) do
    chords.each do |notes|
      high = notes.map { |note| note + 12 }
      play high.shuffle, notes.map { |note| note + 24 }.shuffle
    end
  end
end

with_instrument(:bass, synth: :analog, fx: fx { filter freq: 400 }, volume: 90) do
  cycle(expand: 8, sustain: 0.8) { play :d2, :g1, :c2, :a1 }
end
