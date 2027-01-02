# frozen_string_literal: true

module Negasonic
  module DSL
    # After a play, one of each few notes: every(notes: 3) is the first of each 3, and `at` says another one,
    # or several. See Selection. The count goes on from one cycle to the next. A hold is part of the note before it.
    class EveryNotes < Maybe
      # It can't count cycles at the same time, and it needs the notes of a play, which a `change` has.
      def self.check(cycle, change)
        if cycle
          raise SongError, "every takes cycle or notes, not both. One can follow the other: " \
                           "every(cycle: 4).every(notes: 3) { it + 12 }"
        end
        return if change

        raise SongError, "every(notes: 3) goes after a play: play(:c4, :e4).every(notes: 3) { it + 12 }"
      end

      # `played` is how many times these notes have played before.
      def initialize(note, of, at, played)
        super(note, 1)
        @of = of
        @at = Selection.new(at, :notes, of).numbers
        @count = note.count { |share| !share.hold? }
        @before = (played * @count) % of
      end

      # One for each count to start from that changes some of the notes, and one more if others change none.
      def versions = starts.size + (starts.size < @of / @of.gcd(@count) ? 1 : 0)
      def version(_turn, _luck) = starts.index(@before) || starts.size

      # Each of the notes that change is a list of its own.
      def change(version)
        return note if version == starts.size

        number = starts[version]
        made = note.map do |share|
          next [share] if share.hold?

          number += 1
          @at.include?(((number - 1) % @of) + 1) ? yield([share]) : [share]
        end
        made.flatten(1)
      end

      private

      def starts
        @starts ||= @at.product([*0...@count]).map { |at, place| (at - 1 - place) % @of }
                       .select { |start| (start % @of.gcd(@count)).zero? }.uniq
      end
    end
  end
end
