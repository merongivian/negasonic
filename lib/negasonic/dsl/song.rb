# frozen_string_literal: true

module Negasonic
  module DSL
    # A whole song: its tempo, its synths and effects, and the cycles they play.
    # The code in the editor runs inside this object, so its public methods are what a song can call.
    # The name of a setting alone turns it on: cycle(:punchcard) is cycle(punchcard: true).
    class Song
      include Scales

      BEATS_PER_CYCLE = 4
      TEMPOS = 20..400

      # What a `play` uses at some point of the song: the effect around it, the synth, and the cycle with its
      # attack and release. `punchcard` is the synth's, if it has one.
      Scope = Data.define(:effect, :synth, :cycle, :envelope, :punchcard)

      # The synths and effects, with the outer ones first.
      attr_reader :devices

      def initialize
        @tempo = 120
        @devices = []
        @cycles = []
        @synths = {}
        @punchcards = []
        @scope = Scope.new(nil, Sunvox::SYNTHS.fetch(:analog_generator).with, add_cycle, {}, nil)
      end

      def bpm(tempo)
        unless tempo.is_a?(Numeric) && TEMPOS.cover?(tempo)
          raise SongError, "bpm must be from #{TEMPOS.min} to #{TEMPOS.max}"
        end

        @tempo = tempo
      end

      # Plays the notes in the block with a synth, in a cycle of their own: with_synth(:fm, volume: 80) { play :c4 }
      # Its effects go from left to right: with_synth(:fm, fx: [:distortion, reverb: { wet: 80 }]) { play :c4 }
      def with_synth(name, *switches, volume: 100, fx: [], **settings, &block)
        raise SongError, "with_synth needs a block, like with_synth(:fm) { play :c4 }" unless block

        settings = { **turned_on(switches), **settings }
        cycle = add_cycle(punchcard: settings.delete(:punchcard))
        punchcard = add_punchcard(cycle, Code::SongText.calls(:with_synth, caller_locations).first)
        synth = Sunvox::SYNTHS.fetch(name).with(settings, volume: volume)
        within(synth: synth, effect: add_effects(effects_in(fx).reverse), cycle: cycle, envelope: {},
               punchcard: punchcard, &block)
      end

      # Sends the sound of everything in the block through an effect: with_fx(:reverb, wet: 80) { play :c4 }
      # Or through several, with the outer ones first: with_fx(:reverb, echo: { wet: 80 }) { play :c4 }
      def with_fx(*names, **settings, &block)
        raise SongError, "with_fx needs a block, like with_fx(:reverb) { play :c4 }" unless block

        effects = effects_in(names)
        one = effects.one? && settings.values.grep(Hash).empty?
        within(effect: add_effects(one ? [with_settings(effects.first, settings)] : effects + settings.to_a), &block)
      end

      # A bar that repeats. See CycleOptions. Its attack and release are for the notes in it.
      def cycle(*switches, attack: nil, release: nil, **, &block)
        raise SongError, "cycle needs a block, like cycle { play :c4 }" unless block

        cycle = add_cycle(call: Code::SongText.calls(:cycle, caller_locations).first, **turned_on(switches), **)
        add_punchcard(cycle, cycle.call)
        @scope.punchcard&.add(cycle)
        within(cycle: cycle, envelope: { attack: attack, release: release }.compact, &block)
        cycle.rehearse
      end

      # Notes that share the time of one: play :c4, :e4. The options count before those of the cycle and the synth.
      def play(*notes, sustain: nil, attack: nil, release: nil)
        envelope = @scope.envelope.merge({ attack: attack, release: release }.compact)
        @scope.cycle.play(synth(envelope), notes, Code::SongText.calls(:play, caller_locations), sustain: sustain)
      end

      # Notes for a `play` that take turns, one each time that the cycle plays: play :c4, alternate(:e4, :g4)
      def alternate(*notes) = Alternate.new(notes)
      alias alt alternate

      # One of its notes, at random, each time that the cycle plays: play :c4, choose(:e4, :g4)
      def choose(*notes) = Choose.new(notes)

      # The next notes in each cycle: steps(2, :c4, :e4, :g4) takes turns with [:c4, :e4], [:g4, :c4] and
      # [:e4, :g4]. The number is how many play in each cycle. It can also come last, as per_cycle: 2
      def steps(*notes, per_cycle: nil)
        per_cycle ||= (notes in [Integer, *]) ? notes.shift : BEATS_PER_CYCLE
        alternate(*notes.cycle.each_slice(per_cycle).first(notes.size))
      end

      # Notes that play only some of the times, normally half: play :kick, maybe(:hat, :snare, 0.8)
      # Each one has its own chance, and a list inside is like one note.
      def maybe(*notes)
        chance = (notes in [*, Float]) ? notes.pop : 0.5
        notes.map { |note| Maybe.new(note, chance) }
      end

      def cycles = @cycles.reject(&:empty?)
      def punchcards = @punchcards.reject(&:empty?)
      def calls = [*@cycles.filter_map(&:call), *punchcards.map(&:call), *cycles.flat_map(&:calls)].uniq

      # In seconds.
      def cycle_length = BEATS_PER_CYCLE * 60.0 / @tempo

      private

      def within(**changes)
        outer = @scope
        @scope = outer.with(**changes)
        yield
      ensure
        @scope = outer
      end

      def add_cycle(**) = Cycle.new(**).tap { |cycle| @cycles << cycle }

      # A picture of the cycle, if it asks for one.
      def add_punchcard(cycle, call)
        return unless cycle.punchcard?

        Editor::Punchcard.new(call).tap do |punchcard|
          punchcard.add(cycle)
          @punchcards << punchcard
        end
      end

      def turned_on(names) = names.to_h { |name| [name, true] }

      # Each effect with its settings: [:eq, { echo: { wet: 80 } }] is [[:eq, {}], [:echo, { wet: 80 }]].
      # A setting's name belongs to the effect before it: [:reverb, :freeze] is [[:reverb, { freeze: true }]].
      def effects_in(list)
        [list].flatten.reduce([]) do |(*before, last), fx|
          next [*before, with_settings(last, turned_on([fx]))] if last && setting?(fx, last.first)

          [*before, *[last].compact, *(fx.is_a?(Hash) ? fx : { fx => {} })]
        end
      end

      def with_settings((name, settings), more) = [name, { **settings, **more }]

      # Whether it's a setting of an effect that is on or off. The name of an effect is always the effect.
      def setting?(name, effect)
        !Sunvox::EFFECTS.key?(name) && Sunvox::EFFECTS.fetch(effect).controls[name]&.on_or_off?
      end

      # The outer ones first.
      def add_effects(effects) = effects.reduce(@scope.effect) { |outer, effect| add_effect(*effect, outer) }

      def add_effect(name, settings, outer)
        Sunvox::EFFECTS.fetch(name).with(settings, inside: outer).tap { |device| @devices << device }
      end

      # The device for the synth in use. A synth needs one for each effect that its notes go into. It also needs one
      # for each attack and release, because in SunVox they change every note of a synth, even those that ring.
      def synth(envelope)
        device = @scope.synth.with(envelope).into(@scope.effect)
        @synths[[@scope.synth, device.values, @scope.effect]] ||= device.tap { @devices << device }
      end
    end
  end
end
