# frozen_string_literal: true

module Negasonic
  module DSL
    # The changes of this language that a list of notes can have, around plays: plus(12) { play :c4, :e4 }
    # Each play in the block gets the change, after its own ones. In the block of a play they are one of its lines.
    # What Ruby's lists do by themselves, such as reverse, only goes after the notes.
    module AroundPlays
      EXAMPLES = { plus: "plus(12)", minus: "minus(12)", up: "up(1)", down: "down(1)", repeat: "repeat(2)" }.freeze
      private_constant :EXAMPLES

      def plus(semitones, &) = around_plays(:plus, caller_locations, [semitones], &)
      def minus(semitones, &) = around_plays(:minus, caller_locations, [semitones], &)
      def up(places, **, &) = around_plays(:up, caller_locations, [places], **, &)
      def down(places, **, &) = around_plays(:down, caller_locations, [places], **, &)
      def repeat(times, &) = around_plays(:repeat, caller_locations, [times], &)

      private

      def around_plays(name, locations, arguments, **options, &block)
        return line_of_a_play(name, locations, arguments, options, block) if line?

        example = EXAMPLES[name]
        raise SongError, "#{name} needs its notes before it, such as it.#{example}" if @version
        unless block
          raise SongError, "#{name} needs plays in a block, such as #{example} { play :c4 }, or notes before it, " \
                           "such as play(:c4).#{example}"
        end

        check_whole([], block)
        scoped(changes: [Change.new(name, locations, arguments, options, nil), *@scope.changes], &block)
      end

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
