# frozen_string_literal: true

module Negasonic
  module DSL
    # Notes for a `play` that change each time that its cycle plays: play :c4, alternate(:e4, :g4)
    # In all of them, a list is like one note, and a number is a note unless it has a name.
    module Patterns
      # Notes that take turns: alternate(:e4, :g4)
      def alternate(*notes) = Alternate.new(notes)
      alias alt alternate

      # One of its notes, at random: choose(:e4, :g4)
      def choose(*notes) = Choose.new(notes)

      # Its notes at the same time: stack(:c4, :e4, :g4)
      def stack(*notes) = Stack.new(notes)

      # The next notes in each cycle, normally 4: steps(:c4, :e4, :g4, per_cycle: 2) takes turns with [:c4, :e4],
      # [:g4, :c4] and [:e4, :g4]
      def steps(*notes, per_cycle: Song::BEATS_PER_CYCLE)
        alternate(*notes.cycle.each_slice(per_cycle).first(notes.size))
      end

      # Notes that play only some of the times. Each one has its own chance: maybe(:hat, :snare, chance: 0.8)
      def maybe(*notes, chance: 0.5) = notes.map { |note| Maybe.new(note, chance) }
    end
  end
end
