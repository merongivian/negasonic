# frozen_string_literal: true

module Negasonic
  module DSL
    # Lists of notes to play: play scale(:c, :major)
    # With a block, the numbers in it are positions in the scale: scale(:c4, :major) { play 1, 2, 3 }
    # The notes come from the Sonic Pi code in notes/, and know which call made them.
    module Scales
      NOT_THE_PLAYS = "This block isn't the play's. Give the play parentheses: play(scale(:c4, :major)) { it.reverse }"
      private_constant :NOT_THE_PLAYS

      def scale(*, **, &block)
        notes = generate(:scale, caller_locations, *, **)
        return in_scale(notes, &block) if block

        key = Key.from(notes)
        notes.map { |note| Code::WrittenNote.new(note, [], key) }
      end

      def chord(...) = generate(:chord, caller_locations, ...)
      def chord_degree(...) = generate(:chord_degree, caller_locations, ...)

      private

      def in_scale(notes, &block)
        raise SongError, NOT_THE_PLAYS unless block.arity.zero?

        scoped(positions: Positions.from(notes), &block)
      end

      def generate(kind, locations, *arguments, **options, &block)
        raise SongError, NOT_THE_PLAYS if block

        code = Code::SongText.calls(kind, locations) + Code::WrittenNote.code(arguments)
        options.transform_values! { |one| Code::WrittenNote.plain(one) }
        notes = Negasonic::NotesGeneration.public_send(kind, *Code::WrittenNote.plain(arguments), **options)
        notes.map { |note| Code::WrittenNote.new(note, code, Key::NONE) }
      end
    end
  end
end
