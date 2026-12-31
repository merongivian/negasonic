# frozen_string_literal: true

module Negasonic
  module DSL
    # What decides the random things of a song. In the same turn they always fall the same way, so that the punchcard
    # can know it early. In a freeze, they fall the same way again after some `cycles`.
    class Dice
      def initialize(cycles)
        @cycles = cycles
        @seed = rand
      end

      def another = Dice.new(@cycles)

      # Random numbers for a turn, and for what else makes them different. Ruby's `hash` can't mix them, because it
      # gives other numbers each time that the page opens.
      def roll(turn, *others)
        turn %= @cycles if @cycles
        Random.new([@seed, turn, *others].inspect.unpack1("H*").hex)
      end
    end
  end
end
