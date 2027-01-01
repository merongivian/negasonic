# frozen_string_literal: true

module Negasonic
  module DSL
    # The changes of this language that a list of notes can have, around plays: plus(12) { play :c4, :e4 }
    # Each play in the block gets the change, after its own ones. In the block of a play they are one of its lines.
    # What Ruby's lists do by themselves, such as reverse, only goes after the notes.
    module AroundPlays
      EXAMPLES = { plus: "plus(12)", minus: "minus(12)", up: "up(1)", down: "down(1)", repeat: "repeat(2)",
                   synth: "synth(:fm)", fx: "fx(:reverb)" }.freeze
      private_constant :EXAMPLES

      def plus(semitones, &) = around_plays(:plus, caller_locations, [semitones], &)
      def minus(semitones, &) = around_plays(:minus, caller_locations, [semitones], &)
      def up(places, **, &) = around_plays(:up, caller_locations, [places], **, &)
      def down(places, **, &) = around_plays(:down, caller_locations, [places], **, &)
      def repeat(times, &) = around_plays(:repeat, caller_locations, [times], &)

      # Gives each play in the block the change, and what was before its dot, as if they came after the play:
      # every(cycle: 2).plus(12) { play :c4 }
      def change_plays(change, before = [], &block)
        raise SongError, needs_plays(change.name) unless block

        check_whole([], block)
        steps = []
        chain = Chain.new { |step| steps << step }
        [*before, change].each { |one| chain.add(for_all_plays(one)) }
        scoped(changes: [*steps, *@scope.changes], &block)
      end

      private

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
