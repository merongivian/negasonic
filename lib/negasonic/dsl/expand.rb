# frozen_string_literal: true

module Negasonic
  module DSL
    # Some lines that last `times` cycles, or several times in one: expand(2) { play :c4, :e4 } plays :c4 in the first
    # cycle and :e4 in the second. What is in it takes turns each time that it starts over.
    class Expand < Joined
      WRONG = "expand takes how many cycles it lasts, more than 0, such as expand(2)"
      private_constant :WRONG

      # The notes of a turn: the part of them that falls in it, in the time of one. The block gives all of them for
      # each time that they play.
      def self.part(times, turn)
        start = turn / times
        last = start + (1 / times)
        notes = (start.floor...last.ceil).flat_map { |round| Share.fill(yield(round), 1) }
        _, notes = Late.cut(notes, start % 1)
        cut_end(notes, last - start)
      end

      # A note that goes on after the end knows it, so that it doesn't sound over the play that comes next.
      private_class_method def self.cut_end(notes, time)
        part, after = Late.cut(notes, time)
        return part if part.size + after.size == notes.size

        [*part[...-1], mark(part.last, time)]
      end

      # The voices of a stack can end with other notes.
      private_class_method def self.mark(share, time)
        made = case share.note
               when Step then share.note.with(part: share.size / time)
               when Array then [*share.note[...-1], mark(share.note.last, time)]
               else share.note.map { |one| mark(share.with(note: one), time).note }
               end
        share.with(note: made)
      end

      # How many cycles, as an exact number, so that 1.1 doesn't drift.
      def self.exact(times)
        raise SongError, WRONG unless times.is_a?(Numeric) && times.positive?

        times.rationalize
      end

      # The song's call that made it.
      attr_reader :call

      def initialize(times, lines, song, call)
        super(lines, song) { |notes| notes }
        @times = Expand.exact(times)
        @call = call
      end

      # How far into cycle `number` it starts over, or nil if it doesn't. If it does in every one, that says nothing.
      def start_in(number)
        start = -number % @times
        start if @times > 1 && start < 1
      end

      private

      def notes_in(turn) = Expand.part(@times, turn) { |round| super(round) }

      # All its notes, with the time that they have in the end.
      def examples = [longer(@notes)]

      def longer(notes)
        case notes
        when Step then notes.with(length: notes.length * @times)
        when Share then notes.with(note: longer(notes.note))
        when Changed then Alternate.new(longer(notes.choices))
        else notes.map { |one| longer(one) }
        end
      end
    end
  end
end
