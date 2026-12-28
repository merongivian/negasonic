# frozen_string_literal: true

module Negasonic
  module DSL
    # How a cycle plays: cycle(every: 2, probability: 0.5) { ... }
    CycleOptions = Data.define(:expand, :every, :sustain, :probability, :humanize) do
      def initialize(expand: 1, every: 1, sustain: 0.5, probability: 1, humanize: false) = super
    end

    # A pattern of notes that repeats. Every `play` takes an equal share of it.
    # It turns the pattern into "note" messages with exact times, following its CycleOptions. A song has
    # one for each `with_synth` and `cycle` block, plus one for the notes outside them.
    class Cycle
      # A note in the pattern, the synth that plays it, and the song's code that led to it. Position and
      # length are measured in cycles, not seconds.
      Step = Data.define(:position, :length, :synth, :note, :calls)

      LOUDEST = 129
      HUMAN_DELAY = 0.02 # seconds
      HUMAN_VELOCITY = 90..LOUDEST

      attr_accessor :track

      def initialize(**)
        @options = CycleOptions.new(**)
        @slots = []
      end

      # Several notes in one `play` share its slot, and a list inside shares its own part of it.
      # `calls` are the song's calls that led to it.
      def play(synth, notes, calls)
        raise SongError, "play needs at least one note" if notes.flatten.empty?

        play, *around = calls
        @slots << notes.each_with_index.map do |note, number|
          steps_for(synth, note, [play.with(argument: number), *around])
        end
      end

      def calls = @slots.flatten.flat_map(&:calls)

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

      # The step for a note, or a list of steps for a list of notes.
      def steps_for(synth, written, calls)
        return written.map { |one| steps_for(synth, one, calls) } if written.is_a?(Array)

        note = WrittenNote.plain(written)
        Step.new(0, 0, synth, rest?(note) ? nil : synth.sunvox_note(note), calls + WrittenNote.code(written))
      end

      def rest?(note) = [nil, 0, :rest].include?(note)

      def plays_in?(number) = ((number / @options.expand) % @options.every).zero?

      def steps_to_play(phase)
        all_steps.select { |step| step.position.floor == phase && step.note && rand < @options.probability }
      end

      def all_steps = spread(@slots, 0, Rational(@options.expand, 1))

      # Gives every step of a list an equal part of the time. A list inside it splits its part again.
      def spread(steps, start, length)
        steps.each_with_index.flat_map do |step, index|
          part = length / steps.size
          position = start + (part * index)
          next spread(step, position, part) if step.is_a?(Array)

          step.with(position: position, length: part * @options.sustain)
        end
      end

      def message(step, start, length)
        time = start + (step.position * length).to_f + human_delay
        { do: "note", track: track, note: step.note, vel: velocity, at: time, off: time + (step.length * length).to_f,
          synth: step.synth, calls: step.calls }
      end

      def human_delay = @options.humanize ? rand * HUMAN_DELAY : 0

      def velocity = @options.humanize ? rand(HUMAN_VELOCITY) : LOUDEST
    end
  end
end
