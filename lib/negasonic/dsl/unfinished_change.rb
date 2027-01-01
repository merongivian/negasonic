# frozen_string_literal: true

module Negasonic
  module DSL
    # An every, sometimes, maybe, peek or steps that still needs its block. Only another one can follow it, and goes
    # inside it:
    # every(cycle: 4).sometimes { play :c4 } is every(cycle: 4) { sometimes { play :c4 } }
    # In the block of a play: every(cycle: 4).peek(at: 3, of: 3) { it.reverse }
    class UnfinishedChange
      # What to show if it never gets the block.
      attr_reader :mistake

      # `change` does what it's for, once it has the block.
      def initialize(song, mistake = nil, &change)
        @song = song
        @mistake = mistake
        @change = change
        @missing = true
      end

      def missing? = @missing

      # The block that it gets can be in one that doesn't run in this turn.
      def found = @missing = false

      def every(*, **, &) = followed_by(@song.every(*, **), &)
      def sometimes(*, **, &) = followed_by(@song.sometimes(*, **), &)
      def maybe(*, **, &) = followed_by(@song.maybe(*, **), &)
      def peek(*, **, &) = followed_by(@song.peek(*, **), &)
      def steps(*, **, &) = followed_by(@song.steps(*, **), &)

      def finish(song_block)
        found
        @change.call(song_block)
      end

      private

      def followed_by(other, &song_block)
        both = UnfinishedChange.new(@song) do |block|
          other.found
          finish(proc { other.finish(block) })
        end
        song_block ? both.finish(song_block) : both
      end
    end
  end
end
