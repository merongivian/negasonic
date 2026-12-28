# frozen_string_literal: true

module Negasonic
  module DSL
    # Lists of notes to play: play scale(:c, :major)
    # Song, Instrument and Cycle include it, so these work anywhere in a song. The notes come from the
    # Sonic Pi code in notes/, and know which call made them.
    module Scales
      def scale(...) = generate(:scale, caller_locations, ...)
      def chord(...) = generate(:chord, caller_locations, ...)
      def chord_degree(...) = generate(:chord_degree, caller_locations, ...)

      private

      def generate(kind, locations, *arguments, **)
        code = SongText.calls(kind, locations) | WrittenNote.code(arguments)
        notes = Negasonic::NotesGeneration.public_send(kind, *WrittenNote.plain(arguments), **)
        notes.map { |note| WrittenNote.new(note, code) }
      end
    end
  end
end
