# frozen_string_literal: true

module Negasonic
  module DSL
    # Notes that take turns: alternate(:c4, :e4) is :c4 the first time that its cycle plays, and :e4 the second.
    # A choice can be a list, or take turns too. That one moves on each time that it is chosen.
    class Alternate
      # What to play in a turn, which counts from 0. A list has the same places, with one choice in each.
      def self.pick(notes, turn)
        case notes
        when Alternate, Maybe, Share then notes.pick(turn)
        when Array then notes.map { |one| pick(one, turn) }
        else notes
        end
      end

      attr_reader :choices

      def initialize(choices)
        raise SongError, "#{self.class.name.split('::').last.downcase} needs at least one note" if choices.empty?

        @choices = choices
      end

      def pick(turn)
        round, number = turn.divmod(@choices.size)
        Alternate.pick(@choices[number], round)
      end

      # For the block of a play: what it can be, and which of them it is in a turn. See Maybe#versions.
      def versions(&) = @choices.map(&)

      def version(turn, _luck) = turn % @choices.size

      def map(&) = self.class.new(@choices.map(&))

      # The song's calls behind all its notes. steps can have the same ones many times.
      def calls = @choices.flatten.uniq.flat_map(&:calls)
    end
  end
end
