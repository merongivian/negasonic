# frozen_string_literal: true

module Negasonic
  module DSL
    # Notes that play only if they start in one part of their time: within(:c4, :e4, time: [0, 0.5]) is the first half.
    class Within < Maybe
      def initialize(note, time)
        super(note, 1)
        raise SongError, "within needs two times from 0 to 1, as in within(:c4, :e4, time: [0, 0.5])" unless time?(time)

        @time = time.map(&:rationalize)
      end

      def pick(turn) = Within.new(Alternate.pick(note, turn), @time)

      def map = Within.new(yield(note), @time)

      # A hold belongs to the note before it, which plays whole.
      def chance_of(step, place)
        from, to = @time
        step.hold? || (from...to).cover?(place) ? 1 : 0
      end

      private

      def time?(time)
        time in [Numeric => from, Numeric => to] and from >= 0 && from < to && to <= 1
      end
    end
  end
end
