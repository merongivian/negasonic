# frozen_string_literal: true

module Negasonic
  module Studio
    # The devices that are loaded in SunVox now, and the number that each one has there.
    # There is only room for some, because all of them take time from the sound. When it's full, the ones that weren't
    # used for the longest time leave.
    # When a new song arrives, it keeps the devices that the song still uses, adds the missing ones, and
    # releases the others, which let their effects ring. Kept devices don't cut their sound.
    class Rack
      MOST = 64 # a fast computer can have about 500 of the heaviest ones, but a phone is many times slower
      TOO_MANY = "That's more than #{MOST} synths and effects, and the sound could stop. " \
                 "Plays can share them: fx(:reverb) { play :c4; play :e4 }".freeze
      TAIL = 3 # seconds that echo and reverb may ring on after a device is released

      # How to recognize a device of the last song: first the ones that didn't change, then the same kind.
      SAME = [->(device) { [device.name, device.values] }, :name.to_proc].freeze

      # What to load of a song: all the needed ones, and as many others as there is room for.
      def self.choose(needed, others)
        raise SongError, TOO_MANY if needed.size > MOST

        (needed | others).first(MOST)
      end

      def initialize
        forget
        @last_id = 0
        @late = []
      end

      def id_of(device) = @ids[device]

      # The same for a note, which can need one that isn't loaded. It sounds until `finish`, and what stopped before
      # `start` can leave. Without room, it takes one that is like it.
      def id_for(device, start, finish)
        device = closest_to(device) unless room_for?([*device.around, device], start)
        [*device.around, device].each do |one|
          add_late(one) unless id_of(one)
          @used[one] = [@used[one], finish].max
        end
        id_of(device)
      end

      # What the last notes needed, once.
      def changes(time)
        leaving = unused_longest([@ids.size - MOST, 0].max, time)
        [*release(leaving.map { |device| unload(device) }, time), *@late].tap { @late = [] }
      end

      # Loads a song's devices, with the outer ones first. The changes are heard at `time`.
      def load(devices, time)
        old = @ids
        ids = ids_for(devices)
        forget
        @ids = ids
        changes = devices.flat_map do |device|
          before = old.key(id_of(device))
          before ? [*settings(device, before, time), *connection(device, old[before.inside], time)] : [add(device)]
        end
        changes + release(old.values - @ids.values, time)
      end

      def clear(time)
        release(@ids.values, time).tap { forget }
      end

      private

      # `@used` is when the last note of each one ends.
      def forget
        @ids = {}.compare_by_identity
        @used = Hash.new(0).compare_by_identity
      end

      def room_for?(devices, time) = (@ids.keys.select { |one| @used[one] > time } | devices).size <= MOST

      # The one of its kind with the most effects in common. Without any, it's only the synth, in the outer effects that
      # are there. There are few kinds, so that is a few more at most.
      def closest_to(device)
        same = @ids.keys.select { |one| one.name == device.name }
        same.max_by { |one| (one.around.map(&:name) & device.around.map(&:name)).size } || without_effects(device)
      end

      def without_effects(device) = device.into(device.around.take_while { |effect| id_of(effect) }.last)

      def add_late(device)
        @ids[device] = @last_id += 1
        @late << add(device)
      end

      def unload(device)
        @used.delete(device)
        @ids.delete(device)
      end

      # Those that still sound stay, also if they are a few more than MOST. An effect leaves after what goes into it.
      def unused_longest(count, time)
        silent = @ids.keys.reject { |device| @used[device] > time }
        silent.min_by(count) { |device| [@used[device], -device.around.size] }
      end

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
