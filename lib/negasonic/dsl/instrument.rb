# frozen_string_literal: true

module Negasonic
  module DSL
    # A synth, its effects, and the cycles it plays: what `with_instrument` creates.
    # The code in the `with_instrument` block runs inside this object, so its public methods are what
    # a song can call there.
    class Instrument
      include Scales

      LOUDEST = 400 # percent
      FULL_VOLUME = 256 # what SunVox's amplifier calls 100%

      # `synth` is a name, or a Device: a synth with its own settings.
      def initialize(synth:, fx: [], volume: 100)
        @synth = synth.is_a?(Device) ? synth : SYNTHS.fetch(synth).with
        @devices = [@synth, *effects(fx), amplifier(volume)]
        @main_cycle = Cycle.new(@synth)
        @cycles = [@main_cycle]
      end

      # The chain of modules, from the synth to the volume control.
      attr_reader :devices

      def play(*notes) = @main_cycle.play(*notes)

      def cycle(**, &block)
        raise SongError, "cycle needs a block, like cycle { play :c4 }" unless block

        Cycle.new(@synth, **).tap do |cycle|
          cycle.instance_eval(&block)
          cycle.rehearse
          @cycles << cycle
        end
      end

      def cycles = @cycles.reject(&:empty?)

      # The song's calls that made the synth and the effects.
      def calls = devices.flat_map(&:calls)

      private

      # `fx` is a name, a list of names, or an EffectsSet.
      def effects(fx)
        set = fx.is_a?(EffectsSet) ? fx : EffectsSet.new(Array(fx))
        set.devices
      end

      def amplifier(percent)
        unless percent.is_a?(Numeric) && percent.between?(0, LOUDEST)
          raise SongError, "volume must be from 0 to #{LOUDEST} (100 is normal)"
        end

        EFFECTS.fetch(:amplifier).with(volume: percent * FULL_VOLUME / 100.0)
      end
    end
  end
end
