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

      # For the changes after a play: how many versions of the notes it has, which of them falls in a turn, and what the
      # block makes of that one. See Maybe#version.
      def versions = @choices.size
      def version(turn, _luck) = turn % versions
      def change(version) = yield(@choices[version])

      # How many times what is in it has played before a turn.
      def times(turn) = turn.div(versions)

      # The same, for what counts its notes: one of them plays in each turn.
      def played(turn) = turn

      def map(&) = self.class.new(@choices.map(&))

      # The song's calls behind all its notes. steps can have the same ones many times.
      # What goes inside itself, such as this, has no flat_map or reduce: Ruby in the browser stops with about 26 of
      # them inside each other, and with about 50 maps.
      def calls = choices.flatten.uniq.map(&:calls).flatten(1)
    end
  end
end
