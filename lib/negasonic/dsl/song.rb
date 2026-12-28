# frozen_string_literal: true

module Negasonic
  module DSL
    # A whole song: its tempo and its instruments.
    # The code in the editor runs inside this object, so its public methods are what a song can call
    # at the top level.
    class Song
      include Scales

      BEATS_PER_CYCLE = 4
      TEMPOS = 20..400

      attr_reader :instruments

      def initialize
        @instruments = {}
        @tempo = 120
      end

      def bpm(tempo)
        unless tempo.is_a?(Numeric) && TEMPOS.cover?(tempo)
          raise SongError, "bpm must be from #{TEMPOS.min} to #{TEMPOS.max}"
        end

        @tempo = tempo
      end

      def with_instrument(name, synth: :analog_generator, **, &block)
        name = WrittenNote.plain(name)
        raise SongError, "There are two instruments called #{name.inspect}" if @instruments.key?(name)

        @instruments[name] = Instrument.new(synth: synth, **)
        @instruments[name].instance_eval(&block) if block
      end

      # A synth with its own settings: with_instrument(:bass, synth: synth(:fm, m_volume: 90))
      def synth(name, **settings) = SYNTHS.fetch(name).with(settings, SongText.calls(:synth, caller_locations))

      def fx(&block)
        raise SongError, "fx needs a block, like fx { reverb wet: 80 }" unless block

        EffectsSet.new.tap { |effects| effects.instance_eval(&block) }
      end

      def play(...) = default_instrument.play(...)
      def cycle(...) = default_instrument.cycle(...)

      def cycles = @instruments.values.flat_map(&:cycles)
      def calls = [*@instruments.values, *cycles].flat_map(&:calls).uniq

      # In seconds.
      def cycle_length = BEATS_PER_CYCLE * 60.0 / @tempo

      private

      def default_instrument
        with_instrument(:default) unless @instruments.key?(:default)
        @instruments[:default]
      end
    end
  end
end
