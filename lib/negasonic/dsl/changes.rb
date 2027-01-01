# frozen_string_literal: true

module Negasonic
  module DSL
    # The block of a play. In it, every, sometimes and peek change its notes instead of silencing them, and steps
    # changes the next ones in each cycle:
    # play(:c4, :e4) { every(cycle: 4) { |notes| notes.reverse } }
    # It runs in each turn of its cycle. See Changed.
    module Changes
      ONLY_CHANGES = "Only every, sometimes, maybe, peek, steps, rhythm, alternate, choose and stack can go in the " \
                     "block of a play"
      private_constant :ONLY_CHANGES

      # Before the next line, and at the end of the song too, because a pattern can still be waiting for its block.
      def check_finished
        missing = @unfinished&.find(&:missing?)
        @unfinished = []
        missing&.finish_alone
      end

      private

      # The notes of a play with a block, or with a rhythm around it. Each run of the block has the same random numbers,
      # and what was around it.
      def changing(notes, song_block)
        scope = @scope
        seed = rand(2**64)
        Changed.new(notes) do |turn, &version|
          @version = version
          @times = @played = turn
          scoped(**scope.to_h) { seeded(seed) { in_rhythms(song_block ? changed(notes, song_block) : notes) } }
        ensure
          @version = nil
        end
      end

      def in_rhythms(notes) = @scope.rhythms.reduce(notes) { |list, (hits, of)| list.rhythm(hits, of: of) }

      # An alternate, choose or stack in the block of a play. It takes the notes as the song changed them, and gives
      # back a list too, or one note if it got single ones: it.map { |note| choose(note, note + 12) }
      def choice(notes)
        pattern = yield(Share.lists_for(caller_locations(2, 1).first.base_label, notes))
        list = pattern.change(@version.call(pattern, dice, @times)) { |chosen| chosen }
        notes.all?(Share) ? list.first : list
      end

      # A maybe in the block of a play. In maybe(it, chance: 0.7) each note plays or is silent, and in
      # maybe(chance: 0.2) { it + 12 } each one changes or stays as it was.
      def maybe_each(notes, song_block, chance)
        return change_each(song_block, chance) if notes.empty? && @changing

        case [*notes, *song_block]
        in [Share => note] then note.maybe(chance, dice)
        in [[Share, *] => list] then list.map { |note| note.maybe(chance, dice) }
        else raise SongError, "In the block of a play, maybe takes its notes, such as maybe(it, chance: 0.7)"
        end
      end

      # The notes after the block of a play, or after the block of a pattern in it. That block changes them itself if it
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

      # A pattern in the block of a play. `alone` is for one that changes the notes without a block too.
      def change(notes, song_block, alone: false, &pattern)
        check_no_notes(notes)
        call = Code::SongText.calls(:change, caller_locations).first
        once_it_has_a_block(song_block, alone: alone) { |block| change_with(pattern, call, block) }
      end

      # A maybe with a block, which changes the notes one by one.
      def change_each(song_block, chance)
        call = Code::SongText.calls(:change_each, caller_locations).first
        once_it_has_a_block(song_block) do |block|
          one = Share.one_by_one(block)
          @changing = @changing.flat_map do |note|
            change_from([note]) { change_with(->(list) { Maybe.new(list, chance) }, call, one) }
          end
        end
      end

      def once_it_has_a_block(song_block, alone: false, &)
        check_finished
        return yield(song_block) if song_block
        return unfinished(nil, &) if alone

        unfinished("In the block of a play, every, sometimes, maybe, peek and steps need a block of their own, " \
                   "such as every(cycle: 4) { it.reverse }", &)
      end

      # The block has random numbers of its own in each part, so that a sometimes doesn't depend on what the other
      # patterns do. The notes that it gives remember the song's `call`, so that the editor can light it up with them.
      def change_with(pattern, call, song_block)
        own_dice = dice
        seed = rand(2**64)
        part_seed = seed - 1
        rule = pattern.call(@changing)
        inside(rule, seed) do
          @changing = rule.change(@version.call(rule, own_dice)) do |part|
            srand(part_seed += 1)
            Share.called_by(call, changed(part, song_block))
          end
        end
      end

      # `@times` is how often it has played, so that an alternate in an every still takes turns. `@played` is the same
      # for the notes of any of its turns.
      def inside(pattern, seed, &)
        outer = [@times, @played]
        @times = pattern.times(@times)
        @played = pattern.played(@played)
        seeded(seed, &)
      ensure
        @times, @played = outer
      end

      # Without a block, the next pattern after a dot can still have it.
      def unfinished(message, &)
        mistake = SongError.new(message).tap { |error| error.set_backtrace(caller) } if message
        UnfinishedChange.new(self, mistake, &).tap { |change| (@unfinished ||= []) << change }
      end

      def check_no_notes(notes)
        return if notes.empty?

        raise SongError, "In the block of a play, every, sometimes, peek and steps take no notes. " \
                         "An option needs its name, such as cycle: 4"
      end

      def check_not_changing
        raise SongError, ONLY_CHANGES if @changing
      end
    end
  end
end
