# frozen_string_literal: true

module Negasonic
  module DSL
    # What a song does with the changes after a play: play(:c4, :e4).every(cycle: 4) { it.reverse }
    # Each one works on a list of notes, which are Shares. See Plays for when they run.
    module Changes
      NO_NOTES = "every, sometimes, maybe, peek and steps take no notes after a dot. An option needs its name, " \
                 "such as cycle: 4"
      ONLY_CHANGES = "A block after a play changes its notes, which are in `it`, such as { it.reverse } " \
                     "or { it.peek(at: 2, of: 2) { it + 12 } }"
      STACK_NEEDS_BLOCK = "stack needs the notes to put on top, such as .stack { it + 12 }"
      PLAY_INSIDE = "A play, a cycle or a synth can't go inside another play. " \
                    "Write it on its own line, outside of this one"
      private_constant :NO_NOTES, :ONLY_CHANGES, :STACK_NEEDS_BLOCK

      # Does one of the changes that lists can't do alone. See Change.
      def apply(change, notes)
        outer = @change
        @change = change
        public_send(change.name, notes, *change.arguments, **change.options, &change.block)
      ensure
        @change = outer
      end

      private

      # Does a change of a play, or leaves the notes as they are if it can't take what the changes before it made of
      # them in this turn. If it can't take the `first` ones either, it's a mistake. In the block of a change it always
      # is, and then that whole change is the one that stays out.
      def fit(change, notes, first)
        change.apply(notes)
      rescue DoesNotFit => e
        raise e if @strict || notes.equal?(first)

        change.apply(first)
        notes
      end

      # A change with a condition, or a rhythm. Its block has random numbers of its own in each part, so that a
      # sometimes doesn't depend on what the other changes do.
      def change((notes, *wrong), song_block)
        raise SongError, NO_NOTES if wrong.any?

        own_dice = @change.dice || dice
        seed = rand(2**64) - 1
        rule = yield(notes)
        inside(rule) do
          rule.change(@version.call(rule, own_dice)) do |part|
            srand(seed += 1)
            changed(part, song_block)
          end
        end
      end

      # A maybe, which changes the notes one by one.
      def change_each((notes, *wrong), song_block, chance)
        one = Maybe.one_by_one(song_block)
        notes.map { |note| change([[note], *wrong], one) { |list| Maybe.new(list, chance) } }.flatten(1)
      end

      # A stack: the notes, with others on top.
      def stack_on(notes, song_block)
        raise SongError, STACK_NEEDS_BLOCK unless song_block

        Share.stack([notes, changed(notes, song_block)])
      end

      # What the song's block makes of the notes. Without one they stay, as in a rhythm. They remember the song's call,
      # so that the editor can light it up with them.
      def changed(notes, song_block)
        outer = [@change, @lines]
        @change = @lines = nil
        @reached << outer.first.call
        Share.called_by(outer.first.call, song_block ? SongBlock.new(block_of_lines(song_block)).change(notes) : notes)
      ensure
        @change, @lines = outer
      end

      # A block that doesn't take its notes has a change in each line, each one of what the one before it left:
      # every(cycle: 4) { peek(at: 2, of: 2) { it.reverse } }
      def block_of_lines(song_block)
        return song_block unless song_block.arity.zero?

        proc do |notes|
          first = notes
          @lines = Chain.new { |change| (notes = fit(change, notes, first)) && @lines }
          song_block.call
          @lines.check_finished
          notes
        ensure
          @lines = nil
        end
      end

      # Whether a pattern is a line in such a block. The line before it can't be waiting for its block anymore.
      def line? = @lines && !@change && @lines.check_finished.nil?

      # `@times` is how often it has played, so that an alternate in an every still takes turns. `@played` is the same
      # for the notes of any of its turns.
      def inside(pattern, &)
        outer = [@times, @played, @strict]
        @strict = true
        @times = pattern.times(@times)
        @played = pattern.played(@played)
        with_own_random(&)
      ensure
        @times, @played, @strict = outer
      end

      # An alternate, choose or stack in the block of a change. It takes the notes as the song changed them, and gives
      # back a list too, or one note if it got single ones: it.map { |note| choose(note, note + 12) }
      def choice(notes)
        pattern = yield(Share.lists_for(caller_locations(2, 1).first.base_label, notes))
        list = pattern.change(@version.call(pattern, dice, @times)) { |chosen| chosen }
        notes.all?(Share) ? list.first : list
      end

      # A maybe in the block of a change. In maybe(it, chance: 0.7) each note plays or is silent.
      def maybe_each(notes, song_block, chance)
        case [*notes, *song_block]
        in [Share => note] then note.maybe(chance, dice)
        in [[Share, *] => list] then list.map { |note| note.maybe(chance, dice) }
        else raise SongError, "In a block after a play, maybe takes its notes, such as maybe(it, chance: 0.7)"
        end
      end

      def check_outside
        raise SongError, PLAY_INSIDE if @version
      end

      def check_not_changing
        raise SongError, ONLY_CHANGES if @version
      end
    end
  end
end
