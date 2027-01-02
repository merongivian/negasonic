# frozen_string_literal: true

module Negasonic
  module Code
    # How far a slider goes, from where its number is written: in fx(:reverb, wet: slider(80)), those of reverb's
    # wet. `call` is the song's call around it, `names` are the ones that the call was given, and `options` those that
    # lead to the number, such as [:fx, :reverb, :wet]. `numbers` are the options next to it that have one.
    SliderLimits = Data.define(:synth, :call, :names, :options, :numbers) do
      def initialize(synth: :analog, call: nil, names: [], options: [], numbers: {})
        super(synth: synth, call: call, names: names, options: options, numbers: numbers)
      end

      # The lowest and the highest one. If nothing says them, there is room for twice its value.
      def for(value)
        limits = strict || usual || (value.is_a?(Float) ? 0.0..1.0 : 1..16)
        [limits.min, value].min..(value > limits.max ? value * 2 : limits.max)
      end

      # The ones that the song gives, if what the slider changes can have them.
      def check(range)
        check_strict(range) if strict
        return range unless whole? && range.minmax.any?(Float)

        raise SongError, "#{name} only takes whole numbers, so the limits of its slider can't have decimals"
      end

      # Whether it can only be whole numbers.
      def whole? = !of_sunvox.nil? || %i[of at parts cycle cycles seed num_octaves invert].include?(option)

      private

      def option = options.last
      def name = option || call

      def check_strict(range)
        return if strict.cover?(range)

        lowest, highest = strict.minmax.map(&:to_i)
        raise SongError, "#{name} only goes from #{lowest} to #{highest}, so its slider can't have #{range}"
      end

      # Beyond these, it's a mistake.
      def strict
        return of_sunvox if of_sunvox
        return DSL::Song::TEMPOS if call == :bpm

        case option
        when :chance, :maybe then 0.0..1.0
        when :at, :parts then (1..(numbers[:of] || numbers[:cycle])) if numbers.values_at(:of, :cycle).any?
        end
      end

      def of_sunvox
        return 0..Studio::Device::LOUDEST if call == :synth && options == [:volume]

        control = unit.controls[option] if unit
        control&.range
      end

      # The synth or effect that the option belongs to.
      def unit = Sunvox::EFFECTS[effect] || Sunvox::SYNTHS[synth_of_option]

      def effect = call == :fx && options.size == 1 ? names.last : options[-2]

      # A play and a cycle only have two of the options of their synth.
      def synth_of_option
        return names.first if call == :synth

        synth if %i[play cycle].include?(call) && %i[attack release].include?(option)
      end

      # Enough for most songs, but it can go further.
      def usual
        return { sustain: 0.0..2.0, seed: 1..100 }[option] if option

        case call
        when :play, *Places::TAKE_NOTES then 24..96
        when :+, :- then -24..24
        end
      end
    end
  end
end
