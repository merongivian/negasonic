# frozen_string_literal: true

module Negasonic
  module DSL
    # A note that plays only some of the times: maybe(:hat, chance: 0.8). The chance goes from 0 to 1.
    # The notes of a list play all together or not at all.
    class Maybe
      ONE_NOTE = "In the block of maybe, it is one note, such as maybe { it + 12 }. To change the whole list, " \
                 "use sometimes"
      private_constant :ONE_NOTE

      # The block of a maybe, which gets one note, as one that gets a list. It can give back one note or several.
      def self.one_by_one(block)
        return block if block.arity.zero?

        proc do |(note)|
          made = [block.call(note)].flatten(1)
          Share.list?(made) ? made : raise(SongError, ONE_NOTE)
        rescue NoMethodError => e
          e.receiver.equal?(note) ? raise(SongError, ONE_NOTE) : raise(e)
        end
      end

      attr_reader :note, :chance, :dice

      # `dice` are its own. Without them, it's the cycle's that decide.
      def initialize(note, chance, dice = nil)
        raise SongError, "chance must be from 0 to 1" unless (0..1).cover?(chance)

        @note = note
        @chance = chance
        @dice = dice
      end

      # What it could play in a turn. See Alternate.
      def pick(turn) = Maybe.new(Alternate.pick(note, turn), chance, dice)

      def map = Maybe.new(yield(note), chance, dice)

      # How often one of its steps plays. `place` is where it starts in the time of the notes, from 0 to 1.
      def chance_of(_step, _place) = chance

      # In a block after a play, its notes always play. They have two versions: as the block changes them, and as they
      # are.
      def versions = 2

      # Which of them falls in a turn. `luck` is a number from 0 to 1.
      def version(turn, luck) = luck < pick(turn).chance ? 0 : 1

      def change(version) = version.zero? ? yield(note) : note

      # How many times what is in it has played before a turn. Chance can't tell, so it counts all the turns.
      def times(turn) = turn

      # The same, for what counts its notes.
      def played(turn) = turn

      # The song's calls behind all its notes.
      def calls = [note].flatten.map(&:calls).flatten(1)
    end
  end
end
