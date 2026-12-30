# frozen_string_literal: true

module Negasonic
  module DSL
    # A note in the pattern of a Cycle, the synth that plays it, and the song's code that led to it. Position and
    # length are measured in cycles, not seconds. Until its position is known, the length is a share of its time.
    # `turn` counts the times that its cycle has played.
    # A step never changes: `with` makes another one.
    class Step
      attr_reader :synth, :length, :position, :note, :calls, :turn

      def initialize(synth, length)
        @synth = synth
        @length = length
        @position = 0
        @dice = []
      end

      # The same step, with some values changed: step.with(note: 37)
      def with(**changes) = dup.tap { |copy| changes.each { |name, value| copy.send(:"#{name}=", value) } }

      # Rests and holds don't. A :hold at the very start has no note to keep going.
      def sounds? = note && note != :hold

      # The same step, with one more of the dice that decide if it plays. Steps with a die from the same position play
      # together. It goes first, to have the same number in all of them.
      def with_chance(chance, position) = with(dice: [[position, chance], *@dice])

      # Whether all its dice say so. They fall the same way each time that it asks, so that the punchcard can know it
      # early.
      def plays?(seed, turn)
        @dice.each_with_index.all? do |(position, chance), index|
          Random.new([seed, turn, index, position].hash).rand < chance
        end
      end

      private

      attr_writer :length, :position, :note, :calls, :turn, :dice
    end
  end
end
