# frozen_string_literal: true

module Negasonic
  module DSL
    # Notes that play only in some turns, all together. `turns` are the ones out of each `of`, counted from 0:
    # every(:c4, cycle: 4) is 0...1 of 4, and last(:c4, cycles: 2, of: 8) is 6...8 of 8.
    class Only < Maybe
      def initialize(note, turns, of)
        unless of.is_a?(Integer) && turns.begin.is_a?(Integer) && (0...of).cover?(turns)
          raise SongError, "every and last need whole numbers: every(cycle: 4), last(cycles: 2, of: 8)"
        end

        super(note, 1)
        @turns = turns
        @of = of
      end

      def pick(turn) = Maybe.new(Alternate.pick(note, turn_inside(turn)), now?(turn) ? 1 : 0)

      def map = Only.new(yield(note), @turns, @of)

      private

      def now?(turn) = @turns.cover?(turn % @of)

      # How many times it has played before. An alternate inside moves on only when it plays.
      def turn_inside(turn)
        round, number = turn.divmod(@of)
        (round * @turns.size) + (number - @turns.begin).clamp(0, @turns.size)
      end
    end
  end
end
