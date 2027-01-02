# frozen_string_literal: true

module Negasonic
  module DSL
    # What the numbers of a play are in a scale: scale(:c4, :major) { play 1, 2, 8 } is c4 d4 c5. Before the first one
    # comes -1, because 0 is a rest. Notes with a name stay, and can go up and down in this scale.
    class Positions
      PITCHES = 0..127
      NOT_WHOLE = "In a scale, a position is a whole number, such as play 1, 2, 3"
      private_constant :PITCHES, :NOT_WHOLE

      # From what a song gives as `scale:`, if it does. See Key.from.
      def self.from(scale)
        key = Key.from(scale)
        key && new(key, Key.pitch(Code::WrittenNote.plain(scale).first))
      end

      def initialize(key, first)
        @key = key
        @first = first
      end

      # The notes of a play, with pitches in place of the positions.
      def notes_for(notes) = Transpose.change(notes) { |note| note_for(note) }

      private

      # The notes of another scale keep theirs.
      def note_for(note)
        key = Code::WrittenNote.key(note)
        return note if key&.known?

        number = Code::WrittenNote.plain(note)
        Code::WrittenNote.new(key ? number : pitch_at(number), Code::WrittenNote.code(note), @key)
      end

      def pitch_at(position)
        raise SongError, NOT_WHOLE unless position.is_a?(Integer)

        pitch = @key.move(@first, position.positive? ? position - 1 : position)
        return pitch if PITCHES.cover?(pitch)

        raise SongError, "#{position} is too #{position.positive? ? 'high' : 'low'} here. In a scale, numbers are " \
                         "positions: 1 is its first note. Other notes need their name, such as :c4"
      end
    end
  end
end
