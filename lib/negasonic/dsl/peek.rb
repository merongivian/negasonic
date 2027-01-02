# frozen_string_literal: true

module Negasonic
  module DSL
    # Notes whose time is cut into `of` equal parts, and only those that start in some of the parts play. `at` says
    # which parts it may show, and normally that is all of them. See Selection. `parts` is how many it shows at once:
    # normally 1, or all those of `at`. If it can't show them all, it moves by one in each cycle.
    class Peek < Maybe
      def initialize(note, of, at: nil, parts: nil)
        super(note, 1)
        @of = of
        @places = Selection.new(at, :of, of).numbers
        @parts = parts || (at ? @places.size : 1)
        check_parts
      end

      # An alternate inside moves on after each round, so that none of its notes is always hidden.
      def pick(turn)
        round, number = turn.divmod(rounds)
        Peek.new(Alternate.pick(note, round), @of, at: shown(number))
      end

      def map = Peek.new(yield(note), @of, at: @places, parts: @parts)

      # A hold belongs to the note before it, which plays whole.
      def chance_of(step, place) = step.hold? || @places.include?((place * @of).floor + 1) ? 1 : 0

      # One for each place that it moves to.
      def versions = rounds
      def version(turn, _luck) = turn % rounds
      def times(turn) = turn.div(rounds)

      # The notes, with some of the parts changed. The ones next to each other are one list.
      def change(version)
        places = shown(version)
        parts = Share.cut(note, @of).each.with_index(1).to_a.chunk { |_, place| places.include?(place) }
        made = parts.to_a.map do |shown, part|
          notes = part.flat_map(&:first)
          shown ? yield(notes) : notes
        end
        made.flatten(1)
      end

      private

      def check_parts
        raise SongError, "parts must be a whole number, such as parts: 2" unless @parts.is_a?(Integer) && @parts >= 1
        raise SongError, "parts is #{@parts}, but of is only #{@of}" if @parts > @of
        return if @parts <= @places.size

        raise SongError, "parts is #{@parts}, but at has only #{@places.size}. " \
                         "For more, give at a range, such as at: 1..#{@parts}"
      end

      # How many cycles it takes to show all its parts.
      def rounds = @parts < @places.size ? @places.size : 1

      def shown(number) = @places.rotate(number).first(@parts)
    end
  end
end
