# frozen_string_literal: true

module Negasonic
  module DSL
    # How a cycle plays: cycle(every: 2, maybe: 0.5) { ... }
    CycleOptions = Data.define(:every, :sustain, :maybe, :humanize, :punchcard) do
      def initialize(**given)
        super(every: 1, sustain: 0.5, maybe: false, humanize: false, punchcard: false, **given)
      end
    end

    # A pattern of notes that repeats. Every `play` takes an equal share of it.
    # It turns the pattern into "note" messages with exact times, following its CycleOptions. A song has
    # one for each `synth` and `cycle` block, plus one for the notes outside them.
    class Cycle
      RESTS = [:rest, :r, nil, 0].freeze
      HOLDS = %i[hold h].freeze

      LOUDEST = 129
      HUMAN_DELAY = 0.02 # seconds
      HUMAN_VELOCITY = 90..LOUDEST

      attr_accessor :track

      # The song's `cycle` call that made it, if one did.
      attr_reader :call

      # Its lines, which are what each `play` gives, or a pattern of them.
      attr_reader :options, :slots

      # `dice` decide which of its notes play. `around` are the patterns that everything in it goes through, with the
      # outer ones first.
      def initialize(dice, call: nil, around: [], **)
        @call = call
        @options = CycleOptions.new(**)
        @turns = Turns.new(@options.every)
        @slots = []
        @pattern = around.reverse.reduce(@slots) { |inside, change| change.call(inside) }
        @dice = dice
      end

      # The steps for the notes of a `play`. They share a slot, and a list inside shares its own part of it.
      # `calls` are the song's calls that led to it. `sustain` is the cycle's, unless the `play` has its own.
      # `envelope` is their attack and release.
      def line(synth, notes, calls, sustain:, envelope:)
        raise SongError, "play needs at least one note" if notes.flatten.empty?

        play, *around = calls
        sustain = @options.sustain if sustain.nil?
        step = Step.new(synth, 1 * share(sustain), envelope)
        notes.each_with_index.map do |note, number|
          steps_for(step, note, [play.with(argument: number), *around])
        end
      end

      def calls = [@slots, @pattern].flatten.flat_map(&:calls)

      def empty? = @slots.empty?

      # Whether the editor shows its notes under it.
      def punchcard? = on?(@options.punchcard)

      # Every note that it could play, with all the choices of an alternate or a choose. The same one with the same
      # length comes only once.
      def possible_steps = Layout.new(chance, once: true).place(@slots).select(&:sounds?)

      # Works out the first bar, so that options that can't work fail now and not while playing.
      def rehearse = empty? || messages(0, 0, 1)

      # The notes to play during cycle `number`, which starts at `start` and lasts `length` seconds. The rests and
      # holds are there too, as "rest", because the editor underlines them.
      def messages(number, start, length)
        steps_in(number).select { |step| step.plays?(@dice, step.turn) }
                        .map { |step| message(step, number, start, length) }
      end

      # What its notes in cycle `number` sound with.
      def devices(number)
        steps_in(number).select { |step| step.sounds? && step.plays?(@dice, step.turn) }.map(&:synth).uniq
      end

      # The notes of cycle `number` as the punchcard shows them, in bars. The ones that don't play are there too.
      def boxes(number)
        [*steps_in(number).select(&:sounds?).map { |step| box(step, step.plays?(@dice, step.turn)) },
         *steps_in(number, @turns.skipped).select(&:sounds?).map { |step| box(step, false) }]
      end

      # What starts over in bar `number`: how far into it, and the song's call. What does in every bar says nothing.
      def starts(number)
        starts = expands.map { |expand| [expand.start_in(number), expand.call] }
        starts << [start_in(number), call] if call
        starts.select(&:first)
      end

      private

      # Inside an every, it starts over when it plays.
      def start_in(number)
        return if @pattern.is_a?(Expand)
        return @turns.start_in(number) if @pattern.equal?(@slots)

        turn = @turns.starting_in(number).find { |one| steps_of(one, 0).any? { |step| step.plays?(@dice, one) } }
        (turn * @turns.every) - number if turn
      end

      # Its lines, or the block around them, that last several bars. With an every, they wait for it.
      def expands
        return [] unless @turns.every == 1

        [@pattern].flatten.map { |line| line.is_a?(Share) ? line.note : line }.grep(Expand)
      end

      # The step for a note, or a list of steps for a list of notes.
      def steps_for(step, written, calls)
        case written
        when Choose then written.another.map { |one| steps_for(step, one, calls) }
        when Array, Alternate, Maybe then written.map { |one| steps_for(step, one, calls) }
        when Phrase then raise SongError, "A phrase goes alone in its play, such as play riff"
        when Step then raise SongError, "A pattern with a block goes on a line of its own, without play"
        else
          step.with(note: note_for(step.synth, Code::WrittenNote.plain(written)), key: Code::WrittenNote.key(written),
                    calls: calls + Code::WrittenNote.code(written))
        end
      end

      # What SunVox should play: a note, nil for a rest, or :hold to keep the last note going.
      def note_for(synth, note)
        return if RESTS.include?(note)

        HOLDS.include?(note) ? :hold : synth.sunvox_note(note)
      end

      # What starts in cycle `number`, from every turn that reaches into it. `delays` are how long after its turn.
      def steps_in(number, delays = [0])
        steps = delays.flat_map { |delay| @turns.in(number, delay).flat_map { |turn| steps_of(turn, delay) } }
        steps.select { |step| step.position.floor == number }
      end

      # The steps of a turn, where they are in the song.
      def steps_of(turn, delay)
        start = (turn * @turns.every) + delay
        steps = place([Alternate.pick(@pattern, turn)]) { |step| step.plays?(@dice, turn) }
        steps.map { |step| step.with(turn: turn, position: start + step.position) }
      end

      def place(slots, &) = Layout.new(chance).place(slots, &)

      def box(step, plays)
        { track: track, note: step.note, name: step.synth.note_name(step.note), at: step.position.to_f,
          length: step.length.to_f, plays: plays }
      end

      def message(step, number, start, length)
        { do: step.sounds? ? "note" : "rest", track: track, note: step.note, vel: velocity,
          **times(step, number, start + human_delay, length), synth: step.synth, calls: step.calls }
      end

      # When a step of cycle `number` starts and ends, in seconds.
      def times(step, number, start, length)
        at = start + ((step.position - number) * length).to_f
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
