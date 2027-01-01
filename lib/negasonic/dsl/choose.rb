# frozen_string_literal: true

module Negasonic
  module DSL
    # Like Alternate, but in no order: choose(:c4, :e4) is one of them at random, each time that its cycle plays.
    class Choose < Alternate
      def initialize(choices, dice)
        super(choices)
        @dice = dice
      end

      def pick(turn) = Alternate.pick(@choices.sample(random: @dice.roll(turn)), turn)

      def version(_turn, luck) = (luck * versions).floor

      def map(&) = Choose.new(@choices.map(&), @dice)

      # With dice of its own, because a song can play the same one in several places: [choose(:c4, :e4)] * 2
      def another = Choose.new(@choices, @dice.another)
    end
  end
end
