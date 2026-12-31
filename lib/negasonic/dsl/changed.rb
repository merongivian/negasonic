# frozen_string_literal: true

module Negasonic
  module DSL
    # The notes of a play that change in some turns. Its choices are all that they can be, worked out before the song
    # plays. `pattern` is the every, sometimes or peek that says which one plays in a turn. See Maybe#versions.
    class Changed < Alternate
      # Does something with a list of notes, or with each one that they can be.
      def self.each_list(notes, &)
        notes.is_a?(Changed) ? notes.map { |version| each_list(version, &) } : yield(notes)
      end

      def self.join(notes, more) = each_list(notes) { |first| each_list(more) { |last| first + last } }

      def initialize(pattern, versions, dice)
        super(versions)
        @pattern = pattern
        @dice = dice
      end

      def pick(turn)
        Alternate.pick(@choices[@pattern.version(turn, @dice.roll(turn).rand)], turn)
      end

      def map(&) = Changed.new(@pattern, @choices.map(&), @dice)
    end
  end
end
