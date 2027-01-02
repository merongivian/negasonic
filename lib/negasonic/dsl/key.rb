# frozen_string_literal: true

module Negasonic
  module DSL
    # The notes of a scale in every octave, so that up and down can move a note along it. The notes that `scale` makes
    # have it with them. Any others need it by name: [:a3, :e4].up(1, scale: [:a, :minor])
    class Key
      MISSING = "up and down need to know the scale, such as up(1, scale: [:c, :major]). " \
                "The notes of scale(:c4, :major) know it"
      NO_SCALE = "scale must be the name of one, such as scale: [:c, :major], or a list of its notes"
      private_constant :MISSING, :NO_SCALE

      # What a song gives as `scale:`, if it does: [:c, :major], or a list of notes.
      def self.from(notes)
        return notes if notes.nil? || notes.is_a?(Key)

        pitches = pitches_of(Code::WrittenNote.plain(notes))
        pitches&.any? && pitches.all? ? new(pitches) : raise(SongError, NO_SCALE)
      end

      def self.pitches_of(notes)
        case notes
        in [first, Symbol => name] if NotesGeneration::Scale::SCALE.key?(name)
          pitch(first) && NotesGeneration.scale(pitch(first), name).to_a
        in Array then notes.map { |note| pitch(note) }
        else nil
        end
      end
      private_class_method :pitches_of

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

        key&.known? ? key.move(pitch, places) : raise(SongError, MISSING)
      end

      def initialize(pitches)
        @pitches = pitches.map { |pitch| Sunvox::Synth.tuned(pitch) % 12 }.uniq.sort
      end

      # For the number of a note that had a name, which is never a position. See Positions.
      NONE = new([])

      # Notes that have a name, or are from a chord, aren't from a scale. See NONE.
      def known? = @pitches.any?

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
