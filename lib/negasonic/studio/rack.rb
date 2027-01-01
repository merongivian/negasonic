# frozen_string_literal: true

module Negasonic
  module Studio
    # The devices that are loaded in SunVox now, and the number that each one has there.
    # When a new song arrives, it keeps the devices that the song still uses, adds the missing ones, and
    # releases the others, which let their effects ring. Kept devices don't cut their sound.
    class Rack
      TAIL = 3 # seconds that echo and reverb may ring on after a device is released

      # How to recognize a device of the last song: first the ones that didn't change, then the same kind.
      SAME = [->(device) { [device.name, device.values] }, :name.to_proc].freeze

      def initialize
        @ids = {}.compare_by_identity
        @last_id = 0
        @added = []
      end

      def id_of(device) = @ids[device]

      # The same for a note, which can change to a synth that the song didn't need until now.
      def id_for(device)
        return id_of(device) if id_of(device)

        id_for(device.inside) if device.inside
        @ids[device] = @last_id += 1
        @added << add(device)
        id_of(device)
      end

      # What the last notes needed, once.
      def added = @added.tap { @added = [] }

      # Loads a song's devices, with the outer ones first. The changes are heard at `time`.
      def load(devices, time)
        old = @ids
        @ids = ids_for(devices)
        changes = devices.flat_map do |device|
          before = old.key(id_of(device))
          before ? [*settings(device, before, time), *connection(device, old[before.inside], time)] : [add(device)]
        end
        changes + release(old.values - @ids.values, time)
      end

      def clear(time)
        messages = release(@ids.values, time)
        @ids = {}.compare_by_identity
        messages
      end

      private

      def ids_for(devices)
        ids = {}.compare_by_identity
        SAME.each { |description| ids.merge!(loaded_ids(devices - ids.keys, description, except: ids.values)) }
        (devices - ids.keys).each { |device| ids[device] = @last_id += 1 }
        ids
      end

      # The ids of the loaded devices that match, each used once.
      def loaded_ids(devices, description, except:)
        loaded = @ids.keys.reject { |device| except.include?(id_of(device)) }.group_by(&description)
        devices.each_with_object({}.compare_by_identity) do |device, ids|
          match = loaded[description.call(device)]&.shift
          ids[device] = id_of(match) if match
        end
      end

      def add(device)
        { do: "add", id: id_of(device), type: device.type, values: device.values.to_a, to: id_of(device.inside) }
      end

      def settings(device, before, time)
        device.changes_from(before).map do |control, value|
          { do: "control", id: id_of(device), control: control, value: value, at: time }
        end
      end

      # Where the sound goes, if that changed. No `to` means the speakers.
      def connection(device, before, time)
        to = id_of(device.inside)
        to == before ? [] : [{ do: "connect", id: id_of(device), to: to, at: time }]
      end

      def release(ids, time) = ids.map { |id| { do: "release", id: id, at: time, fade: TAIL } }
    end
  end
end
