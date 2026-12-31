# frozen_string_literal: true

module Negasonic
  module DSL
    # The block of a play. In it, every, sometimes and peek change its notes instead of silencing them, and steps gives
    # the next ones in each cycle:
    # play(:c4, :e4) { every(cycle: 4) { |notes| notes.reverse } }
    # It runs once, before the song plays, so that a mistake in it can't stop the music.
    module Changes
      private

      # The notes of a play after its block, or after the block of a pattern in it. That block changes them itself if it
      # takes them, as in { |notes| notes.reverse }, and if not, the patterns in it do.
      def changed(notes, song_block)
        return Share.changed(notes, song_block) unless song_block.arity.zero?

        change_from(notes, &song_block)
      end

      # `@changing` is the list so far. Each pattern works on what the one before it left.
      def change_from(notes)
        outer = @changing
        @changing = notes
        yield
        @changing
      ensure
        @changing = outer
      end

      # A pattern in the block of a play.
      def change(notes, song_block)
        if notes.any? || !song_block
          raise SongError, "In the block of a play, every, sometimes, peek and steps take no notes. " \
                           "An option needs its name, such as cycle: 4"
        end

        @changing = Changed.each_list(@changing) do |list|
          pattern = yield(list)
          Changed.new(pattern, pattern.versions { |part| changed(part, song_block) }, dice)
        end
      end

      # It changes the notes by itself, so it doesn't need a block.
      def change_steps(notes, count, song_block)
        change(notes, song_block || :itself.to_proc) { |list| Alternate.new(Share.steps(list, count)) }
      end

      def check_not_changing
        raise SongError, "Only every, sometimes, peek and steps can go in the block of a play" if @changing
      end
    end
  end
end
