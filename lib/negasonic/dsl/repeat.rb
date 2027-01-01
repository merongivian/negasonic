# frozen_string_literal: true

module Negasonic
  module DSL
    # Lets a list of notes play each one several times in a row: [:c4, :e4].repeat(2) is [:c4, :c4, :e4, :e4]
    # A block makes each repeat from the one before it: scale(:a3, :minor).repeat(3) { it.up(1) }
    module Repeat
      # Holds stay with their note: [:c4, :hold].repeat(2) is [:c4, :hold, :c4, :hold]
      def repeat(times, &)
        raise SongError, "repeat takes a whole number, such as repeat(2)" unless times.is_a?(Integer) && times >= 1

        slice_before { |note| !Repeat.hold?(note) }.flat_map do |note, *holds|
          Repeat.each_from(note, &).first(times).flat_map { |one| [one, *holds] }
        end
      end

      def self.hold?(note)
        note.is_a?(Share) ? note.hold? : Cycle::HOLDS.include?(Code::WrittenNote.plain(note))
      end

      # The note, and all that can come after it.
      def self.each_from(note)
        return [note].cycle unless block_given?

        Enumerator.produce(note) { |last| check_note(yield(last), last) }
      end

      # In a block after a play the notes are Shares, and they have to stay so.
      def self.check_note(made, last)
        return made if last.is_a?(Share) ? made.is_a?(Share) : made

        raise SongError, "The block of repeat gives back one note, such as repeat(3) { it + 12 }"
      end
      private_class_method :check_note

      Array.include(self)
    end
  end
end
