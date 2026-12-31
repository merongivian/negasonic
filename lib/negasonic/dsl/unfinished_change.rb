# frozen_string_literal: true

module Negasonic
  module DSL
    # A change in the block of a play that still needs its block. Only another change can follow it, and goes inside it:
    # every(cycle: 4).peek(at: 3, of: 3) { it.reverse } is every(cycle: 4) { peek(at: 3, of: 3) { it.reverse } }
    class UnfinishedChange
      # `change` makes the change, once it has the block.
      def initialize(song, &change)
        @song = song
        @change = change
      end

      def every(*, **, &) = followed_by(@song.every(*, **), &)
      def sometimes(*, **, &) = followed_by(@song.sometimes(*, **), &)
      def peek(*, **, &) = followed_by(@song.peek(*, **), &)
      def steps(*, **, &) = followed_by(@song.steps(*, **), &)

      def finish(song_block) = @change.call(song_block)

      private

      def followed_by(other, &song_block)
        both = UnfinishedChange.new(@song) { |block| finish(proc { other.finish(block) }) }
        song_block ? both.finish(song_block) : both
      end
    end
  end
end
