# frozen_string_literal: true

module Negasonic
  module DSL
    # The block of a play. In it, every, sometimes and peek change its notes instead of silencing them, and steps
    # changes the next ones in each cycle:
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

      # A pattern in the block of a play. Its block runs once for each list that the notes can be, always with the same
      # random numbers, so that a sometimes doesn't depend on what the other patterns do.
      def change(notes, song_block)
        check_change(notes, song_block)
        own_dice = dice
        seed = rand(2**64)
        @changing = Changed.each_list(@changing) do |list|
          pattern = yield(list)
          Changed.new(pattern, pattern.versions { |part| seeded(seed) { changed(part, song_block) } }, own_dice)
        end
      end

      def check_change(notes, song_block)
        if notes.any?
          raise SongError, "In the block of a play, every, sometimes, peek and steps take no notes. " \
                           "An option needs its name, such as cycle: 4"
        end
        return if song_block

        raise SongError, "In the block of a play, every, sometimes, peek and steps need a block of their own, " \
                         "such as every(cycle: 4) { it.reverse }"
      end

      def check_not_changing
        raise SongError, "Only every, sometimes, peek and steps can go in the block of a play" if @changing
      end
    end
  end
end
