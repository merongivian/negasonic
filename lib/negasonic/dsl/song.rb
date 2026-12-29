# frozen_string_literal: true

module Negasonic
  module DSL
    # A whole song: its tempo, its synths and effects, and the cycles they play.
    # The code in the editor runs inside this object, so its public methods are what a song can call.
    class Song
      include Scales

      BEATS_PER_CYCLE = 4
      TEMPOS = 20..400

      # What a `play` uses at some point of the song: the effect around it, the synth, and the cycle with its
      # attack and release.
      Scope = Data.define(:effect, :synth, :cycle, :envelope)

      # The synths and effects, with the outer ones first.
      attr_reader :devices

      def initialize
        @tempo = 120
        @devices = []
        @cycles = []
        @synths = {}
        @scope = Scope.new(nil, SYNTHS.fetch(:analog_generator).with, add_cycle, {})
      end

      def bpm(tempo)
        unless tempo.is_a?(Numeric) && TEMPOS.cover?(tempo)
          raise SongError, "bpm must be from #{TEMPOS.min} to #{TEMPOS.max}"
        end

        @tempo = tempo
      end

      # Plays the notes in the block with a synth, in a cycle of their own: with_synth(:fm, volume: 80) { play :c4 }
      # Its effects go from left to right: with_synth(:fm, fx: [:distortion, reverb: { wet: 80 }]) { play :c4 }
      def with_synth(name, volume: 100, fx: [], **settings, &block)
        raise SongError, "with_synth needs a block, like with_synth(:fm) { play :c4 }" unless block

        synth = SYNTHS.fetch(name).with(settings, volume: volume)
        within(synth: synth, effect: add_effects(effects_in(fx).reverse), cycle: add_cycle, envelope: {}, &block)
      end

      # Sends the sound of everything in the block through an effect: with_fx(:reverb, wet: 80) { play :c4 }
      # Or through several, with the outer ones first: with_fx(:reverb, echo: { wet: 80 }) { play :c4 }
      def with_fx(*names, **settings, &block)
        raise SongError, "with_fx needs a block, like with_fx(:reverb) { play :c4 }" unless block

        one = names.one? && settings.values.grep(Hash).empty?
        within(effect: add_effects(one ? [[names.first, settings]] : effects_in([*names, settings])), &block)
      end

      # A bar that repeats. See CycleOptions. Its attack and release are for the notes in it.
      def cycle(attack: nil, release: nil, **, &block)
        raise SongError, "cycle needs a block, like cycle { play :c4 }" unless block

        cycle = add_cycle(call: SongText.calls(:cycle, caller_locations).first, **)
        within(cycle: cycle, envelope: { attack: attack, release: release }.compact, &block)
        cycle.rehearse
      end

      # Notes that share the time of one: play :c4, :e4. The options count before those of the cycle and the synth.
      def play(*notes, sustain: nil, attack: nil, release: nil)
        envelope = @scope.envelope.merge({ attack: attack, release: release }.compact)
        @scope.cycle.play(synth(envelope), notes, SongText.calls(:play, caller_locations), sustain: sustain)
      end

      # Notes for a `play` that take turns, one each time that the cycle plays: play :c4, alternate(:e4, :g4)
      def alternate(*notes) = Alternate.new(notes)

      def cycles = @cycles.reject(&:empty?)
      def calls = [*@cycles.filter_map(&:call), *cycles.flat_map(&:calls)].uniq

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

      # Each effect with its settings: [:eq, { echo: { wet: 80 } }] is [[:eq, {}], [:echo, { wet: 80 }]].
      def effects_in(list) = [list].flatten.flat_map { |fx| fx.is_a?(Hash) ? fx.to_a : [[fx, {}]] }

      # The outer ones first.
      def add_effects(effects) = effects.reduce(@scope.effect) { |outer, effect| add_effect(*effect, outer) }

      def add_effect(name, settings, outer)
        EFFECTS.fetch(name).with(settings, inside: outer).tap { |device| @devices << device }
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
