# frozen_string_literal: true

module Negasonic
  module Studio
    # A synth or effect in a song, with its settings. Each with_fx makes one, and each with_synth that plays notes.
    # SunvoxModule describes what SunVox offers; a Device is one use of it. It holds the value of every
    # control, and knows which effect it is inside, because that is where its sound goes.
    class Device
      LOUDEST = 400 # percent
      FULL_VOLUME = 256 # what SunVox calls 100%

      attr_reader :values, :inside

      # `volume` is how loud its sound comes out, in percent.
      def initialize(sunvox_module, settings, volume: 100, inside: nil)
        unless volume.is_a?(Numeric) && volume.between?(0, LOUDEST)
          raise SongError, "volume must be from 0 to #{LOUDEST} (100 is normal)"
        end

        @sunvox_module = sunvox_module
        @inside = inside
        @values = sunvox_module.controls.values.to_h { |control| [control.index, control.default] }
        @values[:volume] = (volume * FULL_VOLUME / 100.0).round
        change(settings)
      end

      def name = @sunvox_module.name
      def type = @sunvox_module.type
      def sunvox_note(note) = @sunvox_module.sunvox_note(note)
      def note_name(sunvox_note) = @sunvox_module.note_name(sunvox_note)

      # The same synth, with some settings changed.
      def with(settings) = dup.tap { |copy| copy.change(settings) }

      # The same synth, with its sound going into `effect`.
      def into(effect) = dup.tap { |copy| copy.inside = effect }

      # The values that differ from another device of the same kind, as [control, value].
      def changes_from(other) = values.to_a - other.values.to_a

      protected

      attr_writer :inside

      def change(settings)
        @values = @values.dup
        settings.each do |name, value|
          control = @sunvox_module.controls.fetch(name)
          @values[control.index] = control.check(value)
        end
      end
    end
  end
end
