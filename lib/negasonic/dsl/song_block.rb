# frozen_string_literal: true

module Negasonic
  module DSL
    # The block of a change, such as { it.reverse }. It gets notes, which are Shares, and has to give back a list of
    # them.
    class SongBlock
      ONLY_UP_OR_DOWN = "A note in this block can only go up or down, in semitones, such as it + 12"
      NEEDS_LIST = "This block must give back a list of its notes, such as { |notes| notes.reverse }"
      ONLY_ITS_NOTES = "A block can't add notes, silences or smaller lists, only use those in `it`. " \
                       "New ones go in the play"
      private_constant :ONLY_UP_OR_DOWN, :NEEDS_LIST, :ONLY_ITS_NOTES

      def initialize(block)
        @block = block
      end

      # What it makes of the notes, in the same time that they had.
      def change(shares)
        made = made_from(shares)
        made.check_finished if made.is_a?(Chain)
        check_list(made)
        Share.check_any(made)
        Share.fill(made, Share.sum(shares))
      end

      private

      def made_from(shares)
        @block.call(shares.dup) # the song could change the list itself, with reverse!
      rescue NoMethodError => e
        e.receiver.is_a?(Share) ? raise(SongError, ONLY_UP_OR_DOWN) : raise(e)
      end

      def check_list(made)
        return if Share.list?(made)

        raise SongError, made.is_a?(Array) && made.flatten.any?(Share) ? ONLY_ITS_NOTES : NEEDS_LIST
      end
    end
  end
end
