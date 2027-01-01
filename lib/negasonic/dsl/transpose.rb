# frozen_string_literal: true

module Negasonic
  module DSL
    # Lets a list of notes move up and down: scale(:a3, :major) + 12 is 12 semitones higher, and
    # scale(:a3, :major).up(2) is two places higher in the scale. Adding another list still joins them.
    module Transpose
      def +(other) = other.is_a?(Numeric) ? map { |note| Transpose.change(note) { |one| one + other } } : super
      def -(other) = other.is_a?(Numeric) ? self + -other : super

      # The same with a name, for after a dot: play(:c4, :e4).every(cycle: 2).plus(12).reverse
      def plus(semitones) = self + Transpose.number(semitones, "plus")
      def minus(semitones) = self - Transpose.number(semitones, "minus")

      def up(places, scale: nil)
        key = Key.from(scale)
        map { |note| Transpose.change(note) { |one| Transpose.up(one, places, key) } }
      end

      def down(places, scale: nil) = up(Transpose.opposite(places), scale: scale)

      def self.number(value, name)
        raise SongError, "#{name} takes a number, such as #{name}(12)" unless value.is_a?(Numeric)

        value
      end

      # Gives the block each note with a pitch. Rests, holds and drums have none, so they stay.
      def self.change(note, &)
        case note
        when Array, Alternate, Maybe then note.map { |one| change(one, &) }
        when Code::WrittenNote then change_written(note, &)
        when Share then yield note
        else Key.pitch(note)&.then(&) || note
        end
      end

      # It knows its place in the code, and its key.
      def self.change_written(note)
        pitch = Key.pitch(Code::WrittenNote.plain(note))
        pitch ? yield(Code::WrittenNote.new(pitch, note.code, note.key)) : note
      end
      private_class_method :change_written

      # In a block after a play they are Shares, which can have many notes.
      def self.up(note, places, key)
        return note.up(places, scale: key) if note.is_a?(Share)

        key ||= Code::WrittenNote.key(note)
        Code::WrittenNote.new(Key.move(key, Code::WrittenNote.plain(note), places), Code::WrittenNote.code(note), key)
      end

      # What isn't a number stays, and `up` says that it's wrong.
      def self.opposite(places) = places.is_a?(Numeric) ? -places : places

      Array.prepend(self)
    end
  end
end
