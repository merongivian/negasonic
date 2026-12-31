# frozen_string_literal: true

module Negasonic
  module DSL
    # Lets a list of notes move up and down, in semitones: scale(:a3, :major) + 12 is an octave higher.
    # Adding another list still joins them.
    module Transpose
      def +(other) = other.is_a?(Numeric) ? map { |note| Transpose.move(note, other) } : super
      def -(other) = other.is_a?(Numeric) ? self + -other : super

      # Rests, holds and drums have no pitch, so they stay.
      def self.move(note, semitones)
        case note
        when *Cycle::RESTS then note
        when Code::WrittenNote then Code::WrittenNote.new(move(Code::WrittenNote.plain(note), semitones), note.code)
        when Alternate, Maybe then note.map { |one| move(one, semitones) }
        when Symbol, String then move_name(note, semitones)
        else note + semitones
        end
      end

      def self.move_name(name, semitones)
        NotesGeneration::Note.resolve_midi_note(name) + semitones
      rescue NotesGeneration::Note::InvalidNoteError
        name
      end
      private_class_method :move_name

      Array.prepend(self)
    end
  end
end
