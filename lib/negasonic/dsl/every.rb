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
        Maybe.new(Alternate.pick(note, times(turn)), @at.include?((turn % @cycle) + 1) ? 1 : 0)
      end

      def times(turn)
        round, number = turn.divmod(@cycle)
        (round * @at.size) + @at.count { |one| one <= number }
      end

      alias played times

      def map = Every.new(yield(note), @cycle, @at)
    end
  end
end
