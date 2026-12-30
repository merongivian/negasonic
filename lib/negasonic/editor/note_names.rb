# frozen_string_literal: true

module Negasonic
  module Editor
    # The names of notes, drums, scales and chords that the editor can suggest.
    class NoteNames
      # The rest come after these.
      USUAL_SCALES = %i[major minor major_pentatonic minor_pentatonic].freeze
      USUAL_CHORDS = %i[major minor major7 minor7].freeze
      DEGREES = %i[i ii iii iv v vi vii].freeze

      PITCHES = %i[c cs d ds db e eb f fs g gs gb a as ab b bb].freeze
      OCTAVES = [4, 3, 5, 2, 6, 1, 7, 8].freeze # the ones that every synth can play, from the middle

      def to_h
        {
          notes: notes, drums: Sunvox::DrumSynth::DRUMS.keys, rests: %i[rest hold], degrees: DEGREES,
          scales: USUAL_SCALES | names(NotesGeneration::Scale::SCALE),
          chords: USUAL_CHORDS | names(NotesGeneration::Chord::CHORD_LOOKUP)
        }
      end

      private

      # :c4 and the rest, and then the short ones, such as :c
      def notes = PITCHES.product(OCTAVES).map { |note| note.join.to_sym } + PITCHES

      # The ones that can be written as a symbol, such as :minor. :"7sus4" can't.
      def names(list) = list.keys.map(&:to_sym).grep(/\A[a-z]\w*\z/).uniq
    end
  end
end
