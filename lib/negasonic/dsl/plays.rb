# frozen_string_literal: true

module Negasonic
  module DSL
    # What can follow a play, after a dot or in its block, and when it runs: again in each turn of its cycle. See Chain,
    # Changed and Changes.
    module Plays
      TOO_LATE = "The block of this play has ended. Its changes go in that block too"
      private_constant :TOO_LATE

      # Works out the changes of each play now, so that their mistakes show before the song plays.
      def finish
        check_finished
        chains.each(&:check_finished)
        joins.each(&:forget) # a play with a name can have changed after its cycle
        cycles.each(&:calls)
      end

      private

      # A change or a pattern can still be waiting for its block.
      def check_finished
        waiting.shift.check_finished until waiting.empty?
      end

      def waiting = @waiting ||= []

      # What can still change, because a song can give a play a name.
      def chains = @chains ||= []

      # The blocks whose notes change as one list.
      def joins = @joins ||= []

      # Adds a line to the block that the song is in: a part of its cycle, or one more of the notes of a pattern.
      def add(line)
        check_outside
        (@scope.lines || @scope.cycle.slots) << line
      end

      # The same for a play, which has a list of its own if a block around it has :each. Its changes go there.
      def add_play(line)
        return add(line) if @scope.each.empty?

        [line].tap { |own| add(@scope.each.reduce(own) { |lines, join| [joined(lines, join)] }.first) }
      end

      # The lines that a block adds. `change` is for the cycles in it. Without one, it can't have any.
      def collect(change = nil, &)
        lines = []
        scoped(lines: lines, around: change && @scope.around && [*@scope.around, change], &)
        lines.freeze
      end

      # The `line` of a play is the last one of `lines`, until something changes it.
      def chain_after(line, lines, block)
        changes = []
        start = starter(line, lines, changes)
        start.call if @scope.changes.any?
        chain = Chain.new do |change|
          start.call
          changes << change
          chain
        end
        chains << chain
        block ? in_block(chain, block) : chain
      end

      # Puts the notes with their changes in the place of the line. The changes can come later, in another scope.
      def starter(line, lines, changes)
        place = lines.size - 1
        scope = @scope
        changed = nil
        proc do
          raise SongError, TOO_LATE if lines.frozen?

          changed ||= changed_line(line, changes, scope).tap { |made| lines[place] = in_place_of(line, made) }
          changed.forget
        end
      end

      # A phrase keeps its time.
      def in_place_of(line, changed) = line.is_a?(Share) ? line.with(note: changed) : changed

      # The block of a play is one change, which can have others in its lines.
      def in_block(chain, block) = chain.add(Change.new(:then, caller_locations, [], {}, block_of_lines(block)))

      # New ones for each thing that needs them.
      def dice = Dice.new(@scope&.frozen)

      # The notes of a play with changes, or with some around it.
      def changed_line(line, changes, scope)
        kind, all = line.is_a?(Share) ? [ChangedPhrase, line.note] : [Changed, Share.each_of(line, self)]
        kind.new(all, &changing(changes, scope))
      end

      # Does the changes on some notes, for a Changed. Each run has the same random numbers, and what was
      # around it. `strict` is for when all the changes have to fit.
      def changing(changes, scope)
        seed = rand(2**64)
        proc do |notes, turn, strict: false, &version|
          scoped(**scope.to_h) do
            @strict = strict
            seeded(seed) { in_turn(turn, version) { made_by([*changes, *scope.changes], notes) } }
          end
        end
      end

      def in_turn(turn, version)
        @version = version
        @times = @played = turn
        yield
      ensure
        @version = nil
      end

      def made_by(changes, notes)
        list = notes
        changes.each { |change| list = fit(change, list, notes) }
        list
      end

      # Without notes and a block, the block can still come after another dot.
      def waiting?(notes, song_block) = notes.empty? && !song_block && !@change && check_not_changing.nil?

      # The next one after a dot can still have the block: every(cycle: 4).sometimes { play :c4 }
      # The notes in it remember the song's call, so that the editor can light it up with them.
      def unfinished(name, *arguments, mistake: "Give the notes in brackets or in a block", **options)
        change = Change.new(name, caller_locations, arguments, options, nil)
        made = UnfinishedChange.new(self, change, mistake) do |song_block|
          scoped(followed: [*@scope.followed, change.call]) { public_send(name, *arguments, **options, &song_block) }
        end
        made.tap { waiting << made }
      end
    end
  end
end
