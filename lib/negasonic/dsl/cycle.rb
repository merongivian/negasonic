# frozen_string_literal: true

module Negasonic
  module DSL
    # How a cycle plays: cycle(every: 2, probability: 0.5) { ... }
    CycleOptions = Data.define(:expand, :every, :sustain, :probability, :humanize) do
      def initialize(expand: 1, every: 1, sustain: 0.5, probability: 1, humanize: false) = super
    end

    # A pattern of notes that repeats. Every `play` takes an equal share of it.
    # It turns the pattern into "note" messages with exact times, following its CycleOptions. An
    # Instrument has one main cycle, plus one for each `cycle` block.
    class Cycle
      include Scales

      # A note's place in the pattern. Position and length are measured in cycles, not seconds.
      Step = Data.define(:position, :length, :note)

      LOUDEST = 129
      HUMAN_DELAY = 0.02 # seconds
      HUMAN_VELOCITY = 90..LOUDEST

      attr_accessor :track

      def initialize(synth, **)
        @synth = synth
        @options = CycleOptions.new(**)
        @slots = []
      end

      # Several notes in one `play` share its slot.
      def play(*notes)
        notes = notes.flatten
        raise SongError, "play needs at least one note" if notes.empty?

        @slots << notes.map { |note| rest?(note) ? nil : @synth.sunvox_note(note) }
      end

      def empty? = @slots.empty?

      # Works out the first bar, so that options that can't work fail now and not while playing.
      def rehearse = empty? || messages(0, 0, 1)

      # The notes to play during cycle `number`, which starts at `start` and lasts `length` seconds.
      def messages(number, start, length)
        return [] unless plays_in?(number)

        phase = number % @options.expand
        pattern_start = start - (phase * length)
        steps_to_play(phase).map { |step| message(step, pattern_start, length) }
      end

      private

      def rest?(note) = [nil, 0, :rest].include?(note)

      def plays_in?(number) = ((number / @options.expand) % @options.every).zero?

      def steps_to_play(phase)
        all_steps.select { |step| step.position.floor == phase && step.note && rand < @options.probability }
      end

      def all_steps
        slot = Rational(@options.expand, @slots.size)
        @slots.each_with_index.flat_map { |notes, index| steps_in_slot(notes, slot * index, slot / notes.size) }
      end

      def steps_in_slot(notes, start, length)
        notes.each_with_index.map { |note, index| Step.new(start + (length * index), length * @options.sustain, note) }
      end

      def message(step, start, length)
        time = start + (step.position * length).to_f + human_delay
        { do: "note", track: track, note: step.note, vel: velocity, at: time, off: time + (step.length * length).to_f }
      end

      def human_delay = @options.humanize ? rand * HUMAN_DELAY : 0

      def velocity = @options.humanize ? rand(HUMAN_VELOCITY) : LOUDEST
    end
  end
end
