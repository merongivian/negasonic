# frozen_string_literal: true

module Negasonic
  module DSL
    # The changes of this language that a list of notes can have, around plays: plus(12) { play :c4, :e4 }
    # Each play in the block gets the change, after its own ones. In the block of a play they are one of its lines.
    # What needs all the notes together gets them as one list: see Change#joins?. With :each it gets one for each play.
    # What else Ruby's lists do by themselves only goes after the notes.
    module AroundPlays
      EXAMPLES = { plus: "plus(12)", minus: "minus(12)", up: "up(1)", down: "down(1)", repeat: "repeat(2)",
                   synth: "synth(:fm)", fx: "fx(:reverb)", reverse: "reverse", shuffle: "shuffle",
                   rotate: "rotate(1)", late: "late(0.125)", expand: "expand(2)" }.freeze
      ORDERS = %i[reverse shuffle rotate].freeze
      MOST = 4 # inside each other, because more could stop Ruby in the browser
      TOO_MANY = "Only 4 blocks that change all their notes as one list can be inside each other, such as " \
                 "reverse { play :c4 } or peek(of: 2).plus(12) { play :c4, :e4 }"
      EXPAND_INSIDE = "expand goes around the play, or after it: expand(2) { play :c4, :e4 } or " \
                      "play(:c4, :e4).expand(2)"
      private_constant :EXAMPLES, :ORDERS, :MOST, :TOO_MANY, :EXPAND_INSIDE

      def plus(*, **, &) = around_plays(:plus, caller_locations, [*], **, &)
      def minus(*, **, &) = around_plays(:minus, caller_locations, [*], **, &)
      def up(*, **, &) = around_plays(:up, caller_locations, [*], **, &)
      def down(*, **, &) = around_plays(:down, caller_locations, [*], **, &)
      def repeat(*, **, &) = around_plays(:repeat, caller_locations, [*], **, &)
      def reverse(*, **, &) = around_plays(:reverse, caller_locations, [*], **, &)
      def shuffle(*, **, &) = around_plays(:shuffle, caller_locations, [*], **, &)
      def rotate(*, **, &) = around_plays(:rotate, caller_locations, [*], **, &)
      def late(*, **, &) = around_plays(:late, caller_locations, [*], **, &)

      # Its plays last that many cycles: expand(2) { play :c4, :e4 } is :c4 in one, and :e4 in the next. See Expand.
      def expand(*notes, times, &block)
        return expand_now(*notes, times) if @change
        raise SongError, EXPAND_INSIDE if line?

        check_not_changing
        Expand.exact(times)
        return unfinished(:expand, *notes, times, mistake: needs_plays(:expand)) unless block

        check_whole(notes, block)
        call = Code::SongText.calls(:expand, caller_locations).first
        together(->(lines) { expanded(times, lines, call) }, &block)
      end

      # This one only goes after a play, or in its block.
      def palindrome(*, **, &)
        raise SongError, Palindrome::AROUND unless line?

        around_plays(:palindrome, caller_locations, [*], **, &)
      end

      # Gives the plays in the block the change, and what was before its dot: every(cycle: 2).plus(12) { play :c4 }
      def change_plays(change, before = [], &block)
        raise SongError, needs_plays(change.name) unless block

        check_whole([], block)
        steps = steps_of([*before, for_notes(change.for_notes)])
        return scoped(changes: [*steps, *@scope.changes], &block) unless [*before, change].any?(&:joins?)

        together(join_with(steps), each: change.each?, &block)
      end

      private

      # Ruby's lists change their order without the notes that are in chords.
      def for_notes(change)
        return change unless ORDERS.include?(change.name)

        in_order = proc { |notes| Joined.order(notes, change.name, *change.arguments, **change.options) }
        Change.new(:then, caller_locations, [], {}, in_order)
      end

      # As complete changes, each with the conditions before its dot.
      def steps_of(changes)
        steps = []
        chain = Chain.new { |step| steps << step }
        changes.each { |one| chain.add(for_all_plays(one)) }
        steps
      end

      # Changes the notes of the block as one list, or those of each play in it. The changes around them are for their
      # plays, which already have them.
      def together(join, each: false, &)
        raise SongError, TOO_MANY if @scope.joined == MOST

        scoped(joined: @scope.joined + 1) do
          next scoped(each: [join, *@scope.each], &) if each

          lines = collect(join, &)
          add(joined(lines, join)) if lines.any?
        end
      end

      # Makes one list of some lines, with these changes. A cycle gets its lines later.
      def join_with(steps)
        ->(lines) { joins.push(Joined.new(lines, self, &changing(steps, @scope.with(changes: [])))).last }
      end

      def expanded(times, lines, call)
        @reached << call
        joins.push(Expand.new(times, lines, self, call)).last
      end

      # Only in some cycles. Its turns are those in which it plays.
      def expand_now(notes, times)
        Expand.part(Expand.exact(times), @times) { |round| notes.map { |share| share.pick(round) } }
      end

      # The lines keep their time.
      def joined(lines, join) = Share.new(join.call(lines), Share.time_of(lines), self)

      def around_plays(name, locations, arguments, **options, &block)
        return line_of_a_play(name, locations, arguments, options, block) if line?
        raise SongError, "#{name} needs its notes before it, such as it.#{EXAMPLES[name]}" if @version

        change_plays(Change.new(name, locations, arguments, options, nil), &block)
      end

      def needs_plays(name)
        example = EXAMPLES[name]
        "#{name} needs plays in a block, such as #{example} { play :c4 }, or notes before it, " \
          "such as play(:c4).#{example}"
      end

      # A sometimes falls the same for all of them.
      def for_all_plays(change) = change.name == :sometimes ? change.with_dice(dice) : change

      # Only repeat has a block there, which changes each copy of a note.
      def line_of_a_play(name, locations, arguments, options, block)
        if block && name != :repeat
          raise SongError, "In the block of a play, #{name} takes no block, such as #{EXAMPLES[name]}. " \
                           "Other plays can't go inside"
        end
        @lines.add(Change.new(name, locations, arguments, options, block))
      end
    end
  end
end
