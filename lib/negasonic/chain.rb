# frozen_string_literal: true

module Negasonic
  # An instrument's modules as they are loaded in SunVox, from the synth to the volume control.
  # It compares itself with the chain loaded before and returns the messages that build it, change
  # its settings or release it. Rack keeps one for each instrument.
  Chain = Data.define(:id, :devices) do
    # Whether these devices could take over the loaded modules, with only their settings changed.
    def fits?(new_devices) = devices.map(&:name) == new_devices.map(&:name)

    # The messages that turn `old`, the chain loaded before, into this one.
    def changes_from(old, time)
      return [build] unless old&.id == id

      devices.zip(old.devices).each_with_index.flat_map do |(device, old_device), position|
        device.changes_from(old_device).map do |control, value|
          { do: "control", id: id, device: position, control: control, value: value, at: time }
        end
      end
    end

    def release(time, fade) = { do: "release", id: id, at: time, fade: fade }

    private

    def build = { do: "build", id: id, devices: devices.map(&:to_message) }
  end
end
