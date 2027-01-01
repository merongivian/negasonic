# frozen_string_literal: true

module Negasonic
  module Studio
    # A synth or effect in a song, with its settings. Each fx makes one, and each synth that plays notes.
    # A Unit describes what SunVox offers; a Device is one use of it. It holds the value of every control, and knows
    # which effect it is inside, because that is where its sound goes.
    class Device
      LOUDEST = 400 # percent
      FULL_VOLUME = 256 # what SunVox calls 100%

      attr_reader :values, :inside

      # `volume` is how loud its sound comes out, in percent.
      def initialize(unit, settings, volume: 100, inside: nil)
        unless volume.is_a?(Numeric) && volume.between?(0, LOUDEST)
          raise SongError, "volume must be from 0 to #{LOUDEST} (100 is normal)"
        end

        @unit = unit
        @inside = inside
        @values = unit.controls.values.to_h { |control| [control.index, control.default] }
        @values[:volume] = (volume * FULL_VOLUME / 100.0).round
        change(settings)
      end

      def name = @unit.name
      def type = @unit.type
      def sunvox_note(note) = @unit.sunvox_note(note)
      def transpose(sunvox_note, semitones) = @unit.transpose(sunvox_note, semitones)
      def pitch(sunvox_note) = @unit.pitch(sunvox_note)
      def note_name(sunvox_note) = @unit.note_name(sunvox_note)

      # Its kind and its values, to compare it with others quickly.
      def sound = @sound ||= [name, *values.values].join(" ")

      # The effects it is inside, with the outer ones first.
      def around = inside ? [*inside.around, inside] : []

      # The same synth, with some settings changed.
      def with(settings) = dup.tap { |copy| copy.change(settings) }

      # The same synth, with its sound going into `effect`.
      def into(effect) = dup.tap { |copy| copy.inside = effect }

      # The values that differ from another device of the same kind, as [control, value].
      def changes_from(other) = values.to_a - other.values.to_a

      protected

      attr_writer :inside

      def change(settings)
        @sound = nil
        @values = @values.dup
        settings.each do |name, value|
          control = @unit.controls.fetch(name)
          @values[control.index] = control.check(value)
        end
      end
    end
  end
end
