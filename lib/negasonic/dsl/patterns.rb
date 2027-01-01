# frozen_string_literal: true

module Negasonic
  module DSL
    # Notes that change each time that their cycle plays. They go in a play, as in play :c4, alternate(:e4, :g4), or in
    # a block with a line for each one: alternate { play :e4; play :g4 }
    # In all of them, a list is like one note, and a number is a note unless it has a name.
    module Patterns
      # Notes that take turns: alternate(:e4, :g4)
      def alternate(*notes, &block) = pattern(notes, block) { |lines| Alternate.new(lines) }
      def alt(...) = alternate(...)

      # One of its notes, at random: choose(:e4, :g4)
      def choose(*notes, &block) = pattern(notes, block) { |lines| Choose.new(lines, dice) }

      # Its notes at the same time: stack(:c4, :e4, :g4)
      def stack(*notes, &block) = pattern(notes, block) { |lines| Stack.new(lines) }

      # The next notes in each cycle, normally 4: steps(:c4, :e4, :g4, of: 2) takes turns with [:c4, :e4],
      # [:g4, :c4] and [:e4, :g4]
      def steps(*notes, of: Song::BEATS_PER_CYCLE, &block)
        raise SongError, "of must be a whole number, such as of: 4" unless of.is_a?(Integer) && of >= 1
        return change(notes, block) { |list| Alternate.new(Share.steps(list, of)) } if @changing
        return unfinished_pattern { |later| steps(of: of, &later) } if notes.empty? && !block

        pattern(notes, block) { |lines| Alternate.new(lines.cycle.each_slice(of).first(lines.size)) }
      end

      # Notes that play only some of the times. Each one has its own chance: maybe(:hat, :snare, chance: 0.8)
      def maybe(*notes, chance: 0.5, &block)
        return maybe_each(notes, block, chance) if @version
        return unfinished_pattern { |later| maybe(chance: chance, &later) } if notes.empty? && !block

        pattern(notes, block) { |lines| lines.map { |line| Maybe.new(line, chance, dice) } }
      end

      # Notes that play all together in some cycles, and are silent in the others. A block can also go around cycles
      # and synths. This one plays in the first of each 4 cycles: every(:e4, :g4, cycle: 4)
      # `at` says in which of them: at: 4, at: [1, 3] or at: 3..4
      # In the block of a play it can count notes too: every(notes: 3, at: 2) { it + 12 }
      def every(*lines, cycle: nil, notes: nil, at: 1, &block)
        EveryNotes.check(cycle, @changing) if notes
        at = Code::WrittenNote.plain(at)
        whole(lines, block) { |list| notes ? EveryNotes.new(list, notes, at, @played) : Every.new(list, cycle, at) }
      end

      # By chance: sometimes(:e4, :g4, chance: 0.3)
      def sometimes(*notes, chance: 0.5, &block) = whole(notes, block) { |lines| Maybe.new(lines, chance, dice) }

      # The notes that start in one part of the time, and the next part in the next cycle: peek(:c4, :e4, of: 2)
      # `at` stays in the same ones: peek(:c4, :e4, :g4, :b4, at: 1, of: 4), at: [1, 3] or at: 1..3
      # `parts` is how many at once: peek(:c4, :e4, :g4, :b4, parts: 2, of: 4)
      def peek(*notes, of: nil, at: nil, parts: nil, &block)
        whole(notes, block) { |lines| Peek.new(lines, of, at: Code::WrittenNote.plain(at), parts: parts) }
      end

      # Each play in its block has the rhythm, with a note on each x: rhythm("x..x") { play :c4, :e4 }
      # In the block of a play, its notes have it, also without a block. rhythm(3, of: 8) is rhythm("x..x..x.")
      def rhythm(hits, of: nil, &block)
        Rhythm.steps(hits, of)
        return change([], block, alone: true) { |list| OnRhythm.new(list, hits, of) } if @changing
        raise SongError, Rhythm::AFTER_A_LIST if @version
        return unfinished_pattern(Rhythm::NEEDS_BLOCK) { |later| rhythm(hits, of: of, &later) } unless block

        check_whole([], block)
        scoped(rhythms: [[hits, of], *@scope.rhythms], &block)
      end

      # Random things that fall the same way each time that the song loads, and again after some cycles, normally 1:
      # freeze(seed: 30) { play choose(:c4, :e4), :g4 }. Another seed is another melody.
      def freeze(*wrong, seed: 1, cycles: 1, &)
        if wrong.any? || !block_given?
          raise SongError, "freeze needs a block, and its options need their names, like " \
                           "freeze(seed: 30) { play choose(:c4, :e4) }"
        end
        Seeds.check(seed)
        raise SongError, "cycles must be a whole number, such as cycles: 4" unless cycles.is_a?(Integer) && cycles >= 1

        seeded(seed) { scoped(frozen: cycles, &) }
      end

      # Ruby's own, with a seed to get the same number each time that the song loads: rand(60..72, seed: 30)
      def rand(*limits, seed: nil)
        return super(*limits) unless seed

        Seeds.check(seed)
        seeded(seed) { super(*limits) }
      end

      private

      # Everything random in the block comes from the seed. What comes after it doesn't.
      def seeded(seed)
        after = rand(2**64)
        srand(seed)
        yield
      ensure
        srand(after)
      end

      # New ones for each thing that needs them.
      def dice = Dice.new(@scope&.frozen)

      # Adds a line to the block that the song is in: a part of its cycle, or one more of the notes of a pattern.
      def add(line)
        check_not_changing
        (@scope.lines || @scope.cycle) << line
      end

      # The lines that a block adds. `change` is for the cycles in it. Without one, it can't have any.
      def collect(change = nil, &)
        lines = []
        scoped(lines: lines, around: change && @scope.around && [*@scope.around, change], &)
        lines
      end

      # What the given block makes of the notes in brackets, or of the lines of the song's block. That one is a line
      # itself, of the block around it.
      def pattern(notes, song_block, &)
        return choice(notes, &) if @version
        return yield(notes) unless song_block
        raise SongError, "Give the notes in brackets or in a block, but not both" if notes.any?

        yield(collect(&song_block)).tap { |made| add(made) }
      end

      # The same for a pattern that takes its notes as one. The cycles in its block get it too, and without any lines
      # it isn't a line itself.
      def whole(notes, song_block, &change)
        return change(notes, song_block, &change) if @changing
        return unfinished_pattern { |later| whole(notes, later, &change) } if notes.empty? && !song_block

        check_whole(notes, song_block)
        return yield(notes) unless song_block

        lines = collect(change, &song_block)
        add(yield(lines)) if lines.any?
      end

      # The next one after a dot can still have the block: every(cycle: 4).sometimes { play :c4 }
      # The notes in it remember the song's call, so that the editor can light it up with them.
      def unfinished_pattern(mistake = "Give the notes in brackets or in a block")
        call = Code::SongText.calls(:unfinished_pattern, caller_locations).first
        unfinished(mistake) do |song_block|
          scoped(followed: [*@scope.followed, call]) { yield song_block }
        end
      end

      def check_whole(notes, song_block)
        if notes.any? && song_block
          raise SongError, "Give the notes in brackets or in a block, but not both. " \
                           "An option needs its name, such as cycle: 4"
        end
        return if !song_block || song_block.arity.zero?

        raise SongError, "{ |notes| ... } goes in the block of a play: " \
                         "play(:c4, :e4) { every(cycle: 4) { |notes| notes.reverse } }"
      end
    end
  end
end
