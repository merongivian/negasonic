# frozen_string_literal: true

module Negasonic
  module DSL
    # Notes that play one part of their time in each cycle, and the next part in the next one. part(:c4, :e4, of: 2) is
    # the first half, and then the second.
    class Part < Maybe
      def initialize(note, of)
        unless of.is_a?(Integer) && of.positive?
          raise SongError, "part needs a whole number, as in part(:c4, :e4, of: 2)"
        end

        super(note, 1)
        @of = of
      end

      def pick(turn)
        number = turn % @of
        Within.new(Alternate.pick(note, turn), [Rational(number, @of), Rational(number + 1, @of)])
      end

      def map = Part.new(yield(note), @of)
    end
  end
end
