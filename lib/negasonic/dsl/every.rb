# frozen_string_literal: true

module Negasonic
  module DSL
    # Notes that play only in some turns, all together: every(:c4, cycle: 4) is the first of each 4, and `at` says
    # another one, or several. See Selection.
    class Every < Maybe
      def initialize(note, cycle, at)
        super(note, 1)
        @cycle = cycle
        @at = Selection.new(at, :cycle, cycle).numbers
      end

      def pick(turn)
        round, number = turn.divmod(@cycle)
        played = (round * @at.size) + @at.count { |one| one <= number }
        Maybe.new(Alternate.pick(note, played), @at.include?(number + 1) ? 1 : 0)
      end

      def map = Every.new(yield(note), @cycle, @at)
    end
  end
end
