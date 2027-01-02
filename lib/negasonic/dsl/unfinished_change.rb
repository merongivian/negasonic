# frozen_string_literal: true

module Negasonic
  module DSL
    # An every, sometimes, maybe, peek, steps or rhythm around some lines, that still needs its block. Another one can
    # follow it, and goes inside it:
    # every(cycle: 4).sometimes { play :c4 } is every(cycle: 4) { sometimes { play :c4 } }
    # A change after it only happens in its turn, and the plays always sound: every(cycle: 4).plus(12) { play :c4 }
    # After a play it's a Chain instead.
    class UnfinishedChange
      # `change` is what the song wrote, `mistake` what to show if it never gets a block, and `finish` what it does
      # with one.
      def initialize(song, change, mistake, &finish)
        @song = song
        @changes = [change]
        @mistake = mistake
        @finish = finish
        @missing = true
      end

      def every(...) = followed_by(:every, ...)
      def sometimes(...) = followed_by(:sometimes, ...)
      def maybe(...) = followed_by(:maybe, ...)
      def peek(...) = followed_by(:peek, ...)
      def steps(...) = followed_by(:steps, ...)
      def rhythm(...) = followed_by(:rhythm, ...)

      def plus(...) = change_plays(:plus, ...)
      def minus(...) = change_plays(:minus, ...)
      def up(...) = change_plays(:up, ...)
      def down(...) = change_plays(:down, ...)
      def repeat(...) = change_plays(:repeat, ...)
      def reverse(...) = change_plays(:reverse, ...)
      def shuffle(...) = change_plays(:shuffle, ...)
      def rotate(...) = change_plays(:rotate, ...)
      def late(...) = change_plays(:late, ...)
      def expand(...) = change_plays(:expand, ...)
      def synth(...) = change_plays(:synth, ...)
      def fx(...) = change_plays(:fx, ...)

      def palindrome(...) = @song.palindrome(...)

      def finish(song_block)
        @missing = false
        @finish.call(song_block)
      end

      def check_finished
        raise @changes.last.mistake(@mistake) if @missing
      end

      # The block that it gets can be in one that doesn't run in this turn.
      def inside(outer, changes)
        finish = @finish
        @finish = proc { |song_block| outer.finish(proc { finish.call(song_block) }) }
        @changes = [*changes, *@changes]
      end

      private

      def followed_by(name, *, **, &song_block)
        @missing = false
        other = @song.public_send(name, *, **)
        other.inside(self, @changes)
        song_block ? other.finish(song_block) : other
      end

      def change_plays(name, *arguments, **options, &)
        @missing = false
        @song.change_plays(Change.new(name, caller_locations, arguments, options, nil), @changes, &)
      end
    end
  end
end
