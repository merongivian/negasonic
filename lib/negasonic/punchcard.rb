# frozen_string_literal: true

module Negasonic
  # A picture of a song: a card for each cycle, with all its notes. The page draws it in browser/punchcard.js.
  class Punchcard
    # `start` is when the first bar began, in seconds.
    def initialize(song, start)
      @song = song
      @start = start
    end

    def to_h = { start: @start, bar: @song.cycle_length, cycles: cards }

    private

    # Notes that `probability` may skip are there too. A cycle without notes has no card.
    def cards = @song.cycles.map { |cycle| card(cycle) }.reject { |card| card[:notes].empty? }

    # `bars` is how many it lasts, and `every` how often it plays.
    def card(cycle)
      steps = cycle.steps
      { track: cycle.track, synth: steps.first&.synth&.short_name, bars: cycle.options.expand,
        every: cycle.options.every, notes: steps.map { |step| note(step) } }
    end

    # Its place and length are in bars.
    def note(step)
      { at: step.position.to_f, length: step.length.to_f, note: step.note, name: step.synth.note_name(step.note) }
    end
  end
end
