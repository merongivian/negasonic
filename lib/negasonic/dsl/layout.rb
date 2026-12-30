# frozen_string_literal: true

module Negasonic
  module DSL
    # Gives the steps of a turn their position and length, in bars. Lists split their time, a stack shares it, and
    # holds make notes longer. `chance` is how often each note plays.
    class Layout
      def initialize(length, chance)
        @length = length
        @chance = chance
      end

      def place(slots) = hold(spread(slots, 0, @length))

      private

      # Adds the time of each :hold to the notes that end where it starts, and leaves a rest there. If it comes before
      # any note, it stays, for the notes of the list around it.
      def hold(steps)
        early = steps.take_while(&:hold?)
        later = steps.drop(early.size)
        holds = {}
        later.select(&:hold?).reverse_each { |hold| holds[hold.position] = hold.held_by(holds) }
        early + later.map { |step| step.hold? ? step.with(note: nil, ends: nil) : step.held_by(holds) }
      end

      # Gives every step of a list an equal part of the time. A list inside it splits its part again, and
      # choices that weren't made share the same part.
      def spread(steps, start, length)
        steps.each_with_index.flat_map do |step, index|
          part = length / steps.size
          spread_one(step, start + (part * index), part)
        end
      end

      def spread_one(step, start, length)
        case step
        when Array then spread(step, start, length)
        when Stack then spread_stack(step, start, length)
        when Alternate then step.choices.flat_map { |choice| spread_one(choice, start, length) }
        when Maybe then spread([step.note], start, length).map { |one| one.with_chance(step.chance, start) }
        else step.at(start, length).with_chance(@chance, start)
        end
      end

      # Each note of a stack has the whole time, and holds of its own.
      def spread_stack(stack, start, length)
        stack.choices.each_with_index.flat_map do |note, number|
          hold(spread([note], start, length)).map { |step| step.in_layer(number) }
        end
      end
    end
  end
end
