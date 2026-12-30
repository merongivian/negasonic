# frozen_string_literal: true

module Negasonic
  module DSL
    # Notes for a `play` that change each time that its cycle plays: play :c4, alternate(:e4, :g4)
    # In all of them, a list is like one note.
    module Patterns
      # Notes that take turns: alternate(:e4, :g4)
      def alternate(*notes) = Alternate.new(notes)
      alias alt alternate

      # One of its notes, at random: choose(:e4, :g4)
      def choose(*notes) = Choose.new(notes)

      # The next notes in each cycle: steps(2, :c4, :e4, :g4) takes turns with [:c4, :e4], [:g4, :c4] and
      # [:e4, :g4]. The number is how many play in each cycle. It can also come last, as per_cycle: 2
      def steps(*notes, per_cycle: nil)
        per_cycle ||= (notes in [Integer, *]) ? notes.shift : Song::BEATS_PER_CYCLE
        alternate(*notes.cycle.each_slice(per_cycle).first(notes.size))
      end

      # Notes that play only some of the times, normally half. Each one has its own chance: maybe(:hat, :snare, 0.8)
      # The chance can also go first, or as chance: 0.8
      def maybe(*notes, chance: take_chance(notes)) = notes.map { |note| Maybe.new(note, chance) }

      private

      # Takes the chance out of the notes of a `maybe`. It's the only one with a decimal point.
      def take_chance(notes)
        case notes
        in [Float, *] then notes.shift
        in [*, Float] then notes.pop
        else 0.5
        end
      end
    end
  end
end
