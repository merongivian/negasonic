# frozen_string_literal: true

module Negasonic
  module Sunvox
    # A kind of synth or effect that SunVox has, with its names and controls. SunVox calls it a module, but in Ruby that
    # is something else.
    # The catalog lists them all. The ones that play notes are a Synth or DrumSynth. `with` makes a Device from one.
    class Unit
      attr_reader :name, :type, :controls

      # `type` is SunVox's own name for it.
      def initialize(name, type, controls)
        @name = name
        @type = type
        @controls = controls.to_h { |control| [control.name, control] }
      end

      # This unit with its own settings, ready to be used in a song.
      def with(settings = {}, **) = Studio::Device.new(self, settings, **)
    end
  end
end
