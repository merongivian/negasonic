# frozen_string_literal: true

module Negasonic
  module DSL
    # The notes of a play with changes after it. They run again in each turn, only for what falls in it. Its
    # choices are examples of what it can make, for the editor and to find its mistakes before the song plays.
    class Changed < Alternate
      # How many examples it makes, at random, besides those that show each version of each pattern.
      EXAMPLES = 6
      # Several bars ask for the same turns, and steps for the same one many times.
      REMEMBERED = 8

      # `change` runs the song's changes for a turn. It takes a block that says which version of a pattern falls, from
      # the pattern, its dice, and the turn if it counts its own.
      def initialize(notes, &change)
        @notes = notes
        @change = change
        @picked = {}
        super(notes)
        @choices = nil # made when they are needed, because the changes come after the play
      end

      def choices = @choices ||= examples

      def pick(turn)
        @picked.shift if @picked.size > REMEMBERED
        @picked[turn] ||= Alternate.pick(changed_in(turn), turn)
      end

      # Forgets what it worked out, for when a play with a name gets another change after its cycle.
      def forget
        @choices = nil
        @picked.clear
      end

      # The examples can leave out some of the notes.
      def calls = @notes.flat_map(&:calls) + super

      private

      # The examples can miss a mistake that only some patterns together make. It can't stop the music.
      def changed_in(turn)
        @change.call(turn) { |pattern, dice, own = turn| pattern.version(own, dice.roll(turn).rand) }
      rescue StandardError
        @notes
      end

      # In the first one, all the patterns change the notes.
      def examples
        most = 1
        made = []
        while made.size < most
          number = made.size
          made << @change.call(number) do |pattern, _|
            most = [most, pattern.versions].max
            number % pattern.versions
          end
        end
        made + Array.new(EXAMPLES) { |seed| example(Random.new(seed)) }
      end

      def example(random) = @change.call(0) { |pattern, _| random.rand(pattern.versions) }
    end
  end
end
