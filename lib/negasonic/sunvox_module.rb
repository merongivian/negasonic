# frozen_string_literal: true

module Negasonic
  # A kind of synth or effect that SunVox has, with its names and controls.
  # The catalog lists them all. The ones that play notes are a Synth or DrumSynth. `with` makes a Device from one.
  class SunvoxModule
    attr_reader :name, :type, :controls

    # `type` is SunVox's own name for it.
    def initialize(name, type, controls)
      @name = name
      @type = type
      @controls = controls.to_h { |control| [control.name, control] }
    end

    # This module with its own settings, ready to be used in a song. `calls` are the song's calls that ask for it.
    def with(settings = {}, calls = []) = Device.new(self, settings, calls)
  end
end
