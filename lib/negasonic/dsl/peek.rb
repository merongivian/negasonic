# frozen_string_literal: true

module Negasonic
  module DSL
    # Notes whose time is cut into `of` equal parts, and only those that start in some of the parts play. `at` says
    # which parts it may show, counted from 1: a number, a list or a range. Normally that is all of them. `parts` is
    # how many it shows at once: normally 1, or all those of `at`. If it can't show them all, it moves by one in each
    # cycle.
    class Peek < Maybe
      def initialize(note, of, at: nil, parts: nil)
        super(note, 1)
        raise SongError, "of must be a whole number, as in peek(:c4, :e4, of: 2)" unless of.is_a?(Integer) && of >= 1

        @of = of
        @places = places(at)
        @parts = parts || (at ? @places.size : 1)
        check_parts
      end

      # An alternate inside moves on after each round, so that none of its notes is always hidden.
      def pick(turn)
        round, number = moves? ? turn.divmod(@places.size) : [turn, 0]
        Peek.new(Alternate.pick(note, round), @of, at: @places.rotate(number).first(@parts))
      end

      def map = Peek.new(yield(note), @of, at: @places, parts: @parts)

      # A hold belongs to the note before it, which plays whole.
      def chance_of(step, place) = step.hold? || @places.include?((place * @of).floor + 1) ? 1 : 0

      private

      def check_parts
        raise SongError, "parts must be a whole number, such as parts: 2" unless @parts.is_a?(Integer) && @parts >= 1
        raise SongError, "parts is #{@parts}, but of is only #{@of}" if @parts > @of
        return if @parts <= @places.size

        raise SongError, "parts is #{@parts}, but at has only #{@places.size}. " \
                         "For more, give at a range, such as at: 1..#{@parts}"
      end

      def moves? = @parts < @places.size

      # The numbers of the parts that it may show.
      def places(at)
        all = (1..@of).to_a
        found = at.is_a?(Range) ? all.select { |part| at.cover?(part) } : [*(at || all)]
        inside = at.is_a?(Range) ? (1..@of).cover?(at) : (found - all).empty?
        raise SongError, "at must be from 1 to #{@of}, because of is #{@of}" unless inside && found.any?

        found
      end
    end
  end
end
