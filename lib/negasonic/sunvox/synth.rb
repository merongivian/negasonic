# frozen_string_literal: true

module Negasonic
  module Sunvox
    # A SunVox module that plays notes.
    # It turns a note from a song, such as :c4 or 60, into the SunVox note with the same pitch,
    # because SunVox numbers notes differently on each synth.
    class Synth < Unit
      SUNVOX_NOTES = 1..120
      PITCHES = %w[c cs d ds e f fs g gs a as b].freeze

      # A note as SunVox can play it. It has 256 places between a key of a piano and the next one.
      def self.tuned(note)
        whole, part = (note * 256).round.divmod(256)
        part.zero? ? whole : whole + (part / 256.0)
      end

      # `note_offset` is added to a MIDI note to get the SunVox note with the same pitch.
      # `envelope` is for synths with several attacks and releases: the plain names mean the ones of that part.
      def initialize(name, type, controls, note_offset: 0, envelope: nil)
        super(name, type, controls)
        @note_offset = note_offset
        %i[attack release].each { |one| @controls[one] = @controls[:"#{envelope}_#{one}"].called(one) } if envelope
      end

      def sunvox_note(note) = in_range(number_for(note), "Note #{note.inspect}")

      # The SunVox note that is some semitones higher, or lower.
      def transpose(sunvox_note, semitones)
        sign = "+" if semitones.positive?
        in_range(Synth.tuned(sunvox_note + semitones), "The note #{note_name(sunvox_note)} #{sign}#{semitones}")
      end

      # The opposite: the SunVox note for 60 is "c4", and the one for 60.5 is "c4+50", in hundredths of a semitone.
      def note_name(sunvox_note)
        octave, pitch = pitch(sunvox_note).divmod(12)
        cents = (pitch % 1 * 100).round
        "#{PITCHES[pitch]}#{octave - 1}#{"+#{cents}" if cents.positive?}"
      end

      # Its MIDI note.
      def pitch(sunvox_note) = sunvox_note - @note_offset

      private

      def in_range(number, written)
        SUNVOX_NOTES.cover?(number) ? number : raise(DoesNotFit, "#{written} is out of range for #{name}")
      end

      def number_for(note)
        if DrumSynth::DRUMS.key?(note)
          raise SongError, "I can't play #{note.inspect} on #{name}, because it's a drum. " \
                           "Write it like this: synth(:drums) { play #{note.inspect} }"
        end

        midi = Negasonic::NotesGeneration::Note.resolve_midi_note(note)
        raise SongError, "I can't play #{note.inspect}" unless midi.is_a?(Numeric)

        Synth.tuned(midi) + @note_offset
      end
    end
  end
end
