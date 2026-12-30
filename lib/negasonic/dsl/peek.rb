# frozen_string_literal: true

module Negasonic
  module DSL
    # Notes whose time is cut into `of` equal parts, and only those that start in some of the parts play. `at` says
    # which, counted from 1: a number, a list or a range. Without it, it's the next part in each cycle.
    class Peek < Maybe
      def initialize(note, of, at)
        super(note, 1)
        @of = of
        @at = at
        raise SongError, "of must be a whole number, as in peek(:c4, :e4, of: 2)" unless of.is_a?(Integer) && of >= 1
        raise SongError, "at must be from 1 to #{of}, because of is #{of}" unless at.nil? || parts?
      end

      def pick(turn) = Peek.new(Alternate.pick(note, turn), @of, @at || ((turn % @of) + 1))

      def map = Peek.new(yield(note), @of, @at)

      # A hold belongs to the note before it, which plays whole.
      def chance_of(step, place) = step.hold? || shown?((place * @of).floor + 1) ? 1 : 0

      private

      def shown?(part) = @at.nil? || (@at.is_a?(Range) ? @at.cover?(part) : [*@at].include?(part))

      def parts?
        return (1..@of).cover?(@at) if @at.is_a?(Range)

        [*@at].any? && [*@at].all? { |part| part.is_a?(Integer) && part.between?(1, @of) }
      end
    end
  end
end
