# frozen_string_literal: true

module Negasonic
  module DSL
    # How a cycle plays: cycle(every: 2, maybe: 0.5) { ... }
    CycleOptions = Data.define(:expand, :every, :sustain, :maybe, :humanize, :punchcard) do
      def initialize(expand: 1, every: 1, sustain: 0.5, maybe: false, humanize: false, punchcard: false) = super
    end

    # A pattern of notes that repeats. Every `play` takes an equal share of it.
    # It turns the pattern into "note" messages with exact times, following its CycleOptions. A song has
    # one for each `with_synth` and `cycle` block, plus one for the notes outside them.
    class Cycle
      RESTS = [:rest, :r, nil, 0].freeze
      HOLDS = %i[hold h].freeze

      LOUDEST = 129
      HUMAN_DELAY = 0.02 # seconds
      HUMAN_VELOCITY = 90..LOUDEST

      attr_accessor :track

      # The song's `cycle` call that made it, if one did.
      attr_reader :call

      attr_reader :options

      def initialize(call: nil, **)
        @call = call
        @options = CycleOptions.new(**)
        @slots = []
        @seed = rand
      end

      # Several notes in one `play` share its slot, and a list inside shares its own part of it.
      # `calls` are the song's calls that led to it. `sustain` is the cycle's, unless the `play` has its own.
      def play(synth, notes, calls, sustain: nil)
        raise SongError, "play needs at least one note" if notes.flatten.empty?

        play, *around = calls
        sustain = @options.sustain if sustain.nil?
        step = Step.new(0, 1 * share(sustain), synth, nil, nil, [])
        @slots << notes.each_with_index.map do |note, number|
          steps_for(step, note, [play.with(argument: number), *around])
        end
      end

      def calls = @slots.flatten.flat_map(&:calls)

      def empty? = @slots.empty?

      # Whether the editor shows its notes under it.
      def punchcard? = on?(@options.punchcard)

      # Every note that it could play, with all the choices of an alternate or a choose.
      def possible_steps = place(@slots).select(&:sounds?)

      # Works out the first bar, so that options that can't work fail now and not while playing.
      def rehearse = empty? || messages(0, 0, 1)

      # The notes to play during cycle `number`, which starts at `start` and lasts `length` seconds. The rests and
      # holds are there too, as "rest", because the editor underlines them.
      def messages(number, start, length)
        return [] unless plays_in?(number)

        steps_in(number).select { |step| !step.sounds? || plays?(step, number) }
                        .map { |step| message(step, number, start, length) }
      end

      # The notes of cycle `number` as the punchcard shows them, in bars. The ones that don't play are there too.
      def boxes(number)
        steps_in(number).select(&:sounds?).map do |step|
          { track: track, note: step.note, at: (number - phase(number) + step.position).to_f, length: step.length.to_f,
            plays: plays?(step, number) }
        end
      end

      # Whether it starts over in cycle `number`. If it does so in every one, that says nothing.
      def starts_over?(number)
        every > 1 && (number % every).zero?
      end

      private

      # How many bars pass from one turn to the next.
      def every = @options.expand * @options.every

      # The step for a note, or a list of steps for a list of notes.
      def steps_for(step, written, calls)
        case written
        when Array, Alternate, Maybe then written.map { |one| steps_for(step, one, calls) }
        else step.with(note: note_for(step.synth, Code::WrittenNote.plain(written)), calls: calls + Code::WrittenNote.code(written))
        end
      end

      # What SunVox should play: a note, nil for a rest, or :hold to keep the last note going.
      def note_for(synth, note)
        return if RESTS.include?(note)

        HOLDS.include?(note) ? :hold : synth.sunvox_note(note)
      end

      def plays_in?(number) = ((number / @options.expand) % @options.every).zero?

      # Which of its bars cycle `number` is, when it lasts several.
      def phase(number) = number % @options.expand

      # What starts in cycle `number`, even if `every` makes it wait.
      def steps_in(number)
        place(Alternate.pick(@slots, number / every)).select { |step| step.position.floor == phase(number) }
      end

      # Whether a note plays: not if `every` makes it wait, or if one of its dice says no.
      def plays?(step, number) = plays_in?(number) && step.plays?(@seed, number / @options.expand)

      # Gives the steps their position and length.
      def place(slots) = hold(spread(slots, 0, Rational(@options.expand, 1)))

      # Adds the time of each :hold to the step before it.
      def hold(steps)
        steps.slice_before { |step| step.note != :hold }.flat_map do |first, *held|
          [first.with(length: first.length + held.sum(&:length)), *held]
        end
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
        when Alternate then step.choices.flat_map { |choice| spread_one(choice, start, length) }
        when Maybe then spread([step.note], start, length).map { |one| one.with_chance(step.chance, start) }
        else step.with(position: start, length: length * step.length).with_chance(chance, start)
        end
      end

      def message(step, number, start, length)
        { do: step.sounds? ? "note" : "rest", track: track, note: step.note, vel: velocity,
          **times(step, number, start + human_delay, length), synth: step.synth, calls: step.calls }
      end

      # When a step of cycle `number` starts and ends, in seconds.
      def times(step, number, start, length)
        at = start + ((step.position - phase(number)) * length).to_f
        { at: at, off: at + (step.length * length).to_f }
      end

      # An option from 0 to 1 can also be true or false.
      def share(value) = { true => 1, false => 0 }.fetch(value, value)

      # How often its notes play. cycle(:maybe) is half of the times.
      def chance = { true => 0.5, false => 1 }.fetch(@options.maybe, @options.maybe)

      # In Ruby, 0 counts as true.
      def on?(value) = value && value != 0

      def humanize? = on?(@options.humanize)

      def human_delay = humanize? ? rand * HUMAN_DELAY : 0

      def velocity = humanize? ? rand(HUMAN_VELOCITY) : LOUDEST
    end
  end
end
