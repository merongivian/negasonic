# frozen_string_literal: true

module Negasonic
  module DSL
    # The notes of a play with changes after it. They run again in each turn, only for what falls in it. Its
    # choices are examples of what it can make, for the editor and to find its mistakes before the song plays.
    class Changed < Alternate
      # How many examples it makes, at random, besides those that show each version of each pattern.
      EXAMPLES = 6
      # It stops making them after asking so many times which version of a pattern to use. That's a big song.
      ENOUGH = 300
      # Several bars ask for the same turns, and steps for the same one many times.
      REMEMBERED = 8

      # `change` runs the song's changes on the notes for a turn. It takes a block that says which version of a pattern
      # falls, from the pattern, its dice, and the turn if it counts its own.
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
        @choices = @calls = nil
        @picked.clear
      end

      # The examples can leave out some of the notes.
      def calls = @calls ||= @notes.map(&:calls).flatten(1) + super

      private

      # The examples can miss a mistake that only some patterns together make. It can't stop the music.
      def changed_in(turn)
        notes = notes_in(turn)
        @change.call(notes, turn) { |pattern, dice, own = turn| pattern.version(own, dice.roll(turn).rand) }
      rescue StandardError
        notes
      end

      # What the changes get in a turn, and in an example. See ChangedPhrase.
      def notes_in(_turn) = @notes
      def notes_of_example(_number) = @notes
      def fewest = 1

      # In the first one, all the patterns change the notes. Without any condition, all the changes have to fit.
      def examples
        @asked = 0
        @change.call(notes_of_example(0), 0, strict: true) { |pattern, _| pattern.versions - 1 }
        made = each_version
        EXAMPLES.times do |seed|
          random = Random.new(seed)
          made << example(0, seed) { |versions| random.rand(versions) } if @asked < ENOUGH
        end
        made
      end

      def each_version
        most = fewest
        made = []
        while made.size < most && (made.size < 2 || @asked < ENOUGH)
          made << example(made.size) do |versions|
            most = [most, versions].max
            made.size % versions
          end
        end
        made
      end

      def example(turn, number = turn)
        @change.call(notes_of_example(number), turn) do |pattern, _|
          @asked += 1
          yield(pattern.versions)
        end
      end
    end
  end
end
