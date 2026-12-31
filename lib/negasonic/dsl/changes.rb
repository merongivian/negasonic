# frozen_string_literal: true

module Negasonic
  module DSL
    # The block of a play. In it, every, sometimes and peek change its notes instead of silencing them, and steps
    # changes the next ones in each cycle:
    # play(:c4, :e4) { every(cycle: 4) { |notes| notes.reverse } }
    # It runs once, before the song plays, so that a mistake in it can't stop the music.
    module Changes
      # At the end of the song too, because a pattern can still be waiting for its block.
      def check_finished
        raise @missing_blocks.first if @missing_blocks&.any?
      end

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
        check_finished
        @changing
      ensure
        @changing = outer
      end

      # A pattern in the block of a play.
      def change(notes, song_block, &pattern)
        check_no_notes(notes)
        call = Code::SongText.calls(:change, caller_locations).first
        return change_with(pattern, call, song_block) if song_block

        unfinished("In the block of a play, every, sometimes, peek and steps need a block of their own, " \
                   "such as every(cycle: 4) { it.reverse }") { |later| change_with(pattern, call, later) }
      end

      # The block runs once for each list that the notes can be, always with the same random numbers, so that a
      # sometimes doesn't depend on what the other patterns do. The notes that it gives remember the song's `call`, so
      # that the editor can light it up with them.
      def change_with(pattern, call, song_block)
        own_dice = dice
        seed = rand(2**64)
        @changing = Changed.each_list(@changing) do |list|
          rule = pattern.call(list)
          versions = rule.versions { |part| Share.called_by(call, seeded(seed) { changed(part, song_block) }) }
          Changed.new(rule, versions, own_dice)
        end
      end

      # Without a block, the next pattern after a dot can still have it. `@missing_blocks` are the mistakes to show for
      # those that never get it.
      def unfinished(message)
        mistake = SongError.new(message)
        mistake.set_backtrace(caller)
        (@missing_blocks ||= []) << mistake
        UnfinishedChange.new(self) do |song_block|
          @missing_blocks.delete(mistake)
          yield song_block
        end
      end

      def check_no_notes(notes)
        return if notes.empty?

        raise SongError, "In the block of a play, every, sometimes, peek and steps take no notes. " \
                         "An option needs its name, such as cycle: 4"
      end

      def check_not_changing
        raise SongError, "Only every, sometimes, peek and steps can go in the block of a play" if @changing
      end
    end
  end
end
