# frozen_string_literal: true

module Negasonic
  module DSL
    # What can follow a play, after a dot or in its block, and when it runs: again in each turn of its cycle. See Chain,
    # Changed and Changes.
    module Plays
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

      # What follows a play. See PlayLine.
      def chain_after(line, lines, block)
        place = PlayLine.new(line, lines, @scope) { |*changed| changed_line(*changed) }
        chain = Chain.new do |change|
          change.name == :expand ? expand_line(place, *change.arguments, change.call) : place.change(change)
          chain
        end
        chains << chain
        block ? in_block(chain, block) : chain
      end

      def expand_line(place, times, call) = place.replace { |line| expanded(times, [line], call) }

      # The block of a play is one change, which can have others in its lines.
      def in_block(chain, block) = chain.add(Change.new(:then, caller_locations, [], {}, block_of_lines(block)))

      # New ones for each thing that needs them.
      def dice = Dice.new(@scope&.frozen)

      # The notes of a play with changes, or with some around it.
      def changed_line(line, changes, scope)
        change = changing(changes, scope)
        case line
        when Expand then Joined.new([line], self, &change)
        when Share then changed_phrase(line.note, &change)
        else Changed.new(Share.each_of(line, self), &change)
        end
      end

      def changed_phrase(plays, &)
        plays.is_a?(Expand) ? Joined.new([plays], self, &) : ChangedPhrase.new(plays, &)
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
