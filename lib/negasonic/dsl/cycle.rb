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
      # A note in the pattern, the synth that plays it, and the song's code that led to it. Position and
      # length are measured in cycles, not seconds. Until its position is known, the length is a share of its time.
      # `chance` is how often it plays, from 0 to 1.
      Step = Data.define(:position, :length, :synth, :note, :calls, :chance)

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
        step = Step.new(0, 1 * share(sustain), synth, nil, nil, chance)
        @slots << notes.each_with_index.map do |note, number|
          steps_for(step, note, [play.with(argument: number), *around])
        end
      end

      def calls = @slots.flatten.flat_map(&:calls)

      def empty? = @slots.empty?

      # Whether the editor shows its notes under it.
      def punchcard? = on?(@options.punchcard)

      # All the notes that it can play in a turn, in order. Its turns count how often it played.
      def steps(turn) = all_steps(turn).select { |step| sounds?(step) }

      # How many turns it takes until its notes repeat.
      def turns = Alternate.turns(@slots)

      # Works out the first bar, so that options that can't work fail now and not while playing.
      def rehearse = empty? || messages(0, 0, 1)

      # The notes to play during cycle `number`, which starts at `start` and lasts `length` seconds. The rests and
      # holds are there too, as "rest", because the editor underlines them.
      def messages(number, start, length)
        steps_in(number).select { |step| plays?(step, number) }.map { |step| message(step, number, start, length) }
      end

      # The notes that `maybe` skips in cycle `number`, for the punchcard.
      def skipped(number, start, length)
        steps_in(number).reject { |step| plays?(step, number) }.map do |step|
          { do: "skip", track: track, note: step.note, **times(step, number, start, length) }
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
        when Array, Alternate then written.map { |one| steps_for(step, one, calls) }
        when Maybe then steps_for(step.with(chance: step.chance * written.chance), written.note, calls)
        else step.with(note: note_for(step.synth, WrittenNote.plain(written)), calls: calls + WrittenNote.code(written))
        end
      end

      # What SunVox should play: a note, nil for a rest, or :hold to keep the last note going.
      def note_for(synth, note)
        return if RESTS.include?(note)

        HOLDS.include?(note) ? :hold : synth.sunvox_note(note)
      end

      def plays_in?(number) = ((number / @options.expand) % @options.every).zero?

      # What starts in cycle `number`.
      def steps_in(number)
        return [] unless plays_in?(number)

        all_steps(number / every).select { |step| step.position.floor == number % @options.expand }
      end

      # Whether the dice let it play. They always fall the same way for the same step and number, so that the
      # punchcard can know it early.
      def plays?(step, number)
        !sounds?(step) || Random.new([@seed, number, step.position].hash).rand < step.chance
      end

      def all_steps(turn) = hold(spread(Alternate.pick(@slots, turn), 0, Rational(@options.expand, 1)))

      # Adds the time of each :hold to the step before it.
      def hold(steps)
        steps.slice_before { |step| step.note != :hold }.flat_map do |first, *held|
          [first.with(length: first.length + held.sum(&:length)), *held]
        end
      end

      # Gives every step of a list an equal part of the time. A list inside it splits its part again.
      def spread(steps, start, length)
        steps.each_with_index.flat_map do |step, index|
          part = length / steps.size
          position = start + (part * index)
          next spread(step, position, part) if step.is_a?(Array)

          step.with(position: position, length: part * step.length)
        end
      end

      # A :hold at the very start has no note to keep going.
      def sounds?(step) = step.note && step.note != :hold

      def message(step, number, start, length)
        { do: sounds?(step) ? "note" : "rest", track: track, note: step.note, vel: velocity,
          **times(step, number, start + human_delay, length), synth: step.synth, calls: step.calls }
      end

      # When a step of cycle `number` starts and ends, in seconds.
      def times(step, number, start, length)
        at = start + ((step.position - (number % @options.expand)) * length).to_f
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
