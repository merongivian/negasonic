# frozen_string_literal: true

module Negasonic
  module DSL
    # Gives the steps of a turn their position and length, in bars. Lists split their time, a stack shares it, and
    # holds make notes longer. `chance` is how often each note plays.
    class Layout
      # `once` leaves out what is the same as something before it and lasts the same.
      def initialize(length, chance, once: false)
        @length = length
        @chance = chance
        @seen = Set.new if once
      end

      # The block says whether a step plays. A hold that doesn't is a rest.
      def place(slots)
        steps = spread(slots, 0, @length)
        steps = steps.map { |step| step.hold? && !yield(step) ? step.with(note: nil) : step } if block_given?
        hold(steps)
      end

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
        return spread_shares(steps, start, length) if steps.first.is_a?(Share)

        steps.each_with_index.flat_map do |step, index|
          part = length / steps.size
          spread_one(step, start + (part * index), part)
        end
      end

      # The notes that the block of a play got. Each part has its own size.
      def spread_shares(shares, start, length)
        part = length / Share.sum(shares)
        shares.flat_map do |share|
          spread_one(share.note, start, part * share.size).tap { start += part * share.size }
        end
      end

      def spread_one(step, start, length)
        return [] if seen?(step, length)

        case step
        when Array then spread(step, start, length)
        when Stack then spread_stack(step, start, length)
        when Alternate then step.choices.flat_map { |choice| spread_one(choice, start, length) }
        when Maybe then spread_maybe(step, start, length)
        else spread_note(step.at(start, length), start)
        end
      end

      def seen?(step, length) = @seen && !@seen.add?([step, length])

      # The chance of the cycle is only for what sounds.
      def spread_note(step, start) = step.sounds? ? step.with_chance(@chance, start) : step

      # A hold that never plays doesn't make any note longer.
      def spread_maybe(maybe, start, length)
        spread([maybe.note], start, length).map do |step|
          chance = maybe.chance_of(step, (step.position - start) / length)
          step = step.with(note: nil) if step.hold? && chance.zero?
          step.with_chance(chance, start, maybe.dice)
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
