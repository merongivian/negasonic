# frozen_string_literal: true

module Negasonic
  module DSL
    # A whole song: its tempo, its synths and effects, and the cycles they play.
    # The code in the editor runs inside this object, so its public methods are what a song can call.
    # The name of a setting alone turns it on: cycle(:punchcard) is cycle(punchcard: true).
    class Song
      include Scales
      include Patterns
      include Plays
      include Phrases
      include AroundPlays
      include Devices
      include Effects
      include Changes
      include Slider

      BEATS_PER_CYCLE = 4
      TEMPOS = 20..400
      CYCLE_INSIDE = "A cycle can't go inside another one, because they sound at the same time. Put it after the " \
                     "other one's end"
      private_constant :CYCLE_INSIDE

      def initialize
        @tempo = 120
        @devices = []
        @cycles = []
        @synths = {}
        @shared = {}
        @changed = {}
        @reached = Set.new
        @punchcards = []
        @scope = first_scope
        @scope = @scope.with(cycle: add_cycle)
      end

      def bpm(tempo)
        raise SongError, "bpm must be from #{TEMPOS.min} to #{TEMPOS.max}" unless TEMPOS.include?(tempo)

        @tempo = tempo
      end

      # Plays the notes in the block with a synth, in a cycle of their own: synth(:fm, volume: 80) { play :c4 }
      # After a play it's for its notes: play(:c4).synth(:fm). See Devices.
      # Its effects go from left to right: synth(:fm, fx: [:distortion, reverb: { wet: 80 }]) { play :c4 }
      def synth(name, *switches, volume: 100, fx: [], **settings, &block)
        unless block
          return around_plays(:synth, caller_locations, [name, *switches], volume: volume, fx: fx, **settings)
        end

        settings = { **turned_on(switches), **settings }.except(:each) # all its plays have the synth
        cycle = add_cycle(punchcard: settings.delete(:punchcard))
        punchcard = add_punchcard(cycle, Code::SongText.calls(:synth, caller_locations).first)
        synth = Sunvox::SYNTHS.fetch(name).with(settings, volume: volume)
        scoped(synth: synth, effect: add_effects(effects_in(fx).reverse), cycle: cycle, envelope: {},
               punchcard: punchcard, lines: nil, &block)
      end

      # A bar that repeats. See CycleOptions. Its attack and release are for the notes in it.
      def cycle(*switches, attack: nil, release: nil, **, &block)
        raise SongError, "cycle needs a block, like cycle { play :c4 }" unless block
        raise SongError, CYCLE_INSIDE if @scope.cycle.call

        cycle = add_cycle(call: Code::SongText.calls(:cycle, caller_locations).first, **turned_on(switches), **)
        add_punchcard(cycle, cycle.call)
        @scope.punchcard&.add(cycle)
        scoped(cycle: cycle, envelope: { attack: attack, release: release }.compact, lines: nil, &block)
        cycle.rehearse
      end

      # Notes that share the time of one: play :c4, :e4. The options count before those of the cycle and the synth.
      # What follows it can change them: play(:c4, :e4).every(cycle: 4) { it.reverse }. See Chain.
      # Its block is another way to write them, one in each line: play(:c4, :e4) { every(cycle: 4) { it.reverse } }
      def play(*notes, sustain: nil, attack: nil, release: nil, &block)
        check_finished
        envelope = @scope.envelope.merge({ attack: attack, release: release }.compact)
        sustain = @scope.sustain if sustain.nil?
        calls = Code::SongText.calls(:play, caller_locations) + @scope.followed
        scoped(envelope: envelope, sustain: sustain) do
          line = (notes in [Phrase => phrase]) ? line_of(phrase) : line_with(notes, calls)
          chain_after(line, add_play(line), block)
        end
      end

      def cycles = @cycles.reject(&:empty?)
      def punchcards = @punchcards.reject(&:empty?)
      def cards(ranges) = punchcards.map { |punchcard| punchcard.to_h(ranges) }

      # First the same objects, which is fast, because a song with many changes has them thousands of times.
      # Cycles reach the changes of their plays when they give theirs, also those that no note had in the end.
      def calls
        all = [*@cycles.filter_map(&:call), *punchcards.map(&:call), *cycles.flat_map(&:calls), *@reached]
        all.uniq(&:object_id).uniq
      end

      # In seconds.
      def cycle_length = BEATS_PER_CYCLE * 60.0 / @tempo

      private

      def first_scope
        synth = Sunvox::SYNTHS.fetch(:analog_generator).with
        Scope.new(nil, synth, nil, {}, nil, nil, [], nil, [], [], nil, 0, 0, [])
      end

      def line_with(notes, calls)
        @scope.cycle.line(device_for(@scope.envelope), notes, calls, **@scope.to_h.slice(:sustain, :envelope))
      end

      def scoped(**changes)
        outer = @scope
        @scope = outer.with(**changes)
        yield
      ensure
        @scope = outer
      end

      def add_cycle(**)
        check_outside
        unless @scope.around
          raise SongError, "A cycle or synth can't go inside alternate, choose, stack, steps, maybe or a phrase, " \
                           "because it has a time of its own. Put it before or after them, or around the play of " \
                           "a phrase: synth(:fm) { play riff }. Or write its notes in one line, with a list for " \
                           "those that share a part: play :c4, [:e4, :g4]"
        end

        Cycle.new(dice, around: @scope.around, **).tap { |cycle| @cycles << cycle }
      end

      # A picture of the cycle, if it asks for one.
      def add_punchcard(cycle, call)
        return unless cycle.punchcard?

        Editor::Punchcard.new(call).tap do |punchcard|
          punchcard.add(cycle)
          @punchcards << punchcard
        end
      end
    end
  end
end
