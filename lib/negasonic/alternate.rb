# frozen_string_literal: true

module Negasonic
  # Notes that take turns: alternate(:c4, :e4) is :c4 the first time that its cycle plays, and :e4 the second.
  # A choice can be a list, or take turns too. That one moves on each time that it is chosen.
  class Alternate
    # What to play in a turn, which counts from 0. A list has the same places, with one choice in each.
    def self.pick(notes, turn)
      case notes
      when Alternate then notes.pick(turn)
      when Array then notes.map { |one| pick(one, turn) }
      else notes
      end
    end

    # How many turns it takes until everything repeats.
    def self.turns(notes)
      case notes
      when Alternate then notes.turns
      when Array then notes.map { |one| turns(one) }.reduce(1, :lcm)
      else 1
      end
    end

    def initialize(choices)
      raise SongError, "alternate needs at least one note" if choices.empty?

      @choices = choices
    end

    def pick(turn)
      round, number = turn.divmod(@choices.size)
      Alternate.pick(@choices[number], round)
    end

    def turns = @choices.size * Alternate.turns(@choices)

    def map(&) = Alternate.new(@choices.map(&))

    # The song's calls behind all its notes.
    def calls = @choices.flatten.flat_map(&:calls)
  end
end
