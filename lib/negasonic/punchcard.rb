# frozen_string_literal: true

module Negasonic
  # A picture of the cycles with `punchcard: true`: a card for each one, with all its notes. browser/punchcard.js
  # draws them, and the page shows each one under its cycle.
  class Punchcard
    # `start` is when the first bar began, in seconds. `ranges` has the pieces of code of the song's calls.
    def initialize(song, start, ranges)
      @song = song
      @start = start
      @ranges = ranges
    end

    def to_h = { start: @start, bar: @song.cycle_length, cycles: cards }

    private

    # Notes that `probability` may skip are there too. A cycle without notes has no card.
    def cards
      cards = @song.cycles.select(&:punchcard?).map { |cycle| card(cycle) }
      cards.reject { |card| card[:turns].all?(&:empty?) }
    end

    # `bars` is how many it lasts, and `every` how often it plays. `turns` has the notes of each time that it plays.
    def card(cycle)
      { line: last_line(cycle.call), track: cycle.track, bars: cycle.options.expand, every: cycle.options.every,
        turns: Array.new(cycle.turns) { |turn| cycle.steps(turn).map { |step| note(step) } } }
    end

    # Where the cycle ends, or where it starts if its piece of code isn't known.
    def last_line(call)
      _, (line,) = @ranges.fetch(call) { return call.line - 1 }.last
      line
    end

    # Its place and length are in bars.
    def note(step)
      { at: step.position.to_f, length: step.length.to_f, note: step.note, name: step.synth.note_name(step.note) }
    end
  end
end
