# frozen_string_literal: true

module Negasonic
  module DSL
    # When a cycle plays. A turn is each time that it does. `length` is how many bars a turn lasts, and `every` is how
    # many pass from one turn to the next. They are exact, so that 1.1 doesn't drift.
    class Turns
      attr_reader :length, :every

      # The options of a cycle. Its `every` counts turns, and not bars.
      def initialize(expand, every)
        @length = expand.rationalize
        @every = @length * every.rationalize
      end

      # The ones that reach into bar `number`, when they start `delay` bars late.
      def in(number, delay)
        first = ((number - delay - length) / every).floor + 1
        [first, 0].max...((number - delay + 1) / every).ceil
      end

      # The ones that start in bar `number`.
      def starting_in(number) = self.in(number, 0).select { |turn| (turn * every).floor == number }

      # When the ones that `every` skips would start, after one that plays.
      def skipped = (1...(every / length).floor).map { |number| number * length }

      # How far into bar `number` one starts, or nil if none does. If one does in every bar, that says nothing.
      def start_in(number)
        start = -number % every
        start if every > 1 && start < 1
      end
    end
  end
end
