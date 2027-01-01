# frozen_string_literal: true

module Negasonic
  module DSL
    # An every, sometimes, maybe, peek, steps or rhythm that still needs its block. Only another one can follow it, and
    # goes inside it:
    # every(cycle: 4).sometimes { play :c4 } is every(cycle: 4) { sometimes { play :c4 } }
    # In the block of a play: every(cycle: 4).peek(at: 3, of: 3) { it.reverse }
    class UnfinishedChange
      # `change` does what it's for, once it has the block. `mistake` is what to show if it never gets it. Without one,
      # it doesn't need it, as in every(cycle: 4).rhythm("x..x")
      def initialize(song, mistake, &change)
        @song = song
        @mistake = mistake
        @change = change
        @missing = true
      end

      def missing? = @missing

      def every(...) = followed_by(:every, ...)
      def sometimes(...) = followed_by(:sometimes, ...)
      def maybe(...) = followed_by(:maybe, ...)
      def peek(...) = followed_by(:peek, ...)
      def steps(...) = followed_by(:steps, ...)
      def rhythm(...) = followed_by(:rhythm, ...)

      def finish(song_block)
        @missing = false
        @change.call(song_block)
      end

      def finish_alone
        raise @mistake if @mistake

        finish(proc { |notes| notes })
      end

      # The block that it gets can be in one that doesn't run in this turn.
      def inside(outer)
        change = @change
        @change = proc { |song_block| outer.finish(proc { change.call(song_block) }) }
      end

      private

      def followed_by(name, *, **, &song_block)
        @missing = false
        other = @song.public_send(name, *, **)
        other.inside(self)
        song_block ? other.finish(song_block) : other
      end
    end
  end
end
