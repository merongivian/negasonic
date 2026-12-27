# frozen_string_literal: true

module Negasonic
  # A synth or effect with the settings chosen in a song.
  # SunvoxModule describes what SunVox offers; a Device is one use of it. It holds the value of
  # every control, and can tell which ones differ from another Device.
  class Device
    attr_reader :values, :calls

    def initialize(sunvox_module, settings, calls)
      @sunvox_module = sunvox_module
      @calls = calls
      @values = sunvox_module.controls.values.to_h { |control| [control.index, control.default] }
      settings.each { |name, value| set(name, value) }
    end

    def name = @sunvox_module.name
    def sunvox_note(note) = @sunvox_module.sunvox_note(note)

    # The controls that differ from another device of the same kind, as [index, value].
    def changes_from(other) = values.to_a - other.values.to_a

    def to_message = { type: @sunvox_module.type, values: values.to_a }

    private

    def set(name, value)
      control = @sunvox_module.controls.fetch(name)
      @values[control.index] = control.check(value)
    end
  end
end
