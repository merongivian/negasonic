# frozen_string_literal: true

module Negasonic
  module DSL
    # The notes of a scale in every octave, so that up and down can move a note along it. The notes that `scale` makes
    # have it with them. Any others need it by name: [:a3, :e4].up(1, scale: scale(:a3, :minor))
    class Key
      MISSING = "up and down need notes from a scale, such as scale(:a3, :major), or its name: up(1, scale: notes)"
      private_constant :MISSING

      # What a song gives as `scale:`, if it does.
      def self.from(notes)
        return notes if notes.nil? || notes.is_a?(Key)

        pitches = notes.is_a?(Array) ? Code::WrittenNote.plain(notes).map { |note| pitch(note) } : []
        return new(pitches) if pitches.any? && pitches.all?

        raise SongError, "scale must be a list of notes, such as scale: scale(:a3, :major)"
      end

      # The number of a note, or nil for what has no pitch, such as a rest or a drum.
      def self.pitch(note)
        return if [*Cycle::RESTS, *Cycle::HOLDS].include?(note)

        pitch = NotesGeneration::Note.resolve_midi_note(note)
        pitch if pitch.is_a?(Numeric)
      rescue NotesGeneration::Note::InvalidNoteError
        nil
      end

      # Where a pitch is after some places in its key, if it has one.
      def self.move(key, pitch, places)
        raise SongError, "up and down need a whole number, such as up(2)" unless places.is_a?(Integer)

        key ? key.move(pitch, places) : raise(SongError, MISSING)
      end

      def initialize(pitches)
        @pitches = pitches.map { |pitch| Sunvox::Synth.tuned(pitch) % 12 }.uniq.sort
      end

      # The same scale from another note.
      def +(other) = Key.new(@pitches.map { |pitch| pitch + other })

      def move(pitch, places)
        octave, start = closest(pitch).divmod(12)
        octaves, place = (@pitches.index(start) + places).divmod(@pitches.size)
        ((octave + octaves) * 12) + @pitches[place]
      end

      private

      # A note out of the scale goes to the closest one in it, or the higher one of two.
      def closest(pitch)
        octave = pitch.div(12) * 12
        near = [octave - 12, octave, octave + 12].flat_map { |start| @pitches.map { |one| start + one } }
        near.min_by { |one| [(one - pitch).abs, -one] }
      end
    end
  end
end
