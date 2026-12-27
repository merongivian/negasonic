# frozen_string_literal: true

module Negasonic
  module DSL
    # Lists of notes to play: play scale(:c, :major)
    # Song, Instrument and Cycle include it, so these work anywhere in a song. The notes come from the
    # Sonic Pi code in notes/.
    module Scales
      def scale(...) = Negasonic::NotesGeneration.scale(...).to_a
      def chord(...) = Negasonic::NotesGeneration.chord(...).to_a
      def chord_degree(...) = Negasonic::NotesGeneration.chord_degree(...).to_a
    end
  end
end
