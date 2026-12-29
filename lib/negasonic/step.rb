# frozen_string_literal: true

module Negasonic
  # A note in the pattern of a Cycle, the synth that plays it, and the song's code that led to it. Position and
  # length are measured in cycles, not seconds. Until its position is known, the length is a share of its time.
  # It only plays if all its `dice` say so. Each one is a position in the cycle and a chance from 0 to 1.
  Step = Data.define(:position, :length, :synth, :note, :calls, :dice) do
    # Rests and holds don't. A :hold at the very start has no note to keep going.
    def sounds? = note && note != :hold

    # Notes with a chance from the same position play together. The new one goes first, to have the same number in all.
    def with_chance(chance, position) = with(dice: [[position, chance], *dice])

    # The dice fall the same way each time that it asks, so that the punchcard can know it early.
    def plays?(seed, turn)
      dice.each_with_index.all? do |(position, chance), index|
        Random.new([seed, turn, index, position].hash).rand < chance
      end
    end
  end
end
