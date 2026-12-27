# frozen_string_literal: true

module Negasonic
  # The modules that are loaded in SunVox now, one Chain for each instrument.
  # When a new song arrives, it keeps the chains that only need new settings, builds the missing
  # ones, and releases the ones that are no longer used, which fade out while their effects ring.
  class Rack
    TAIL = 3 # seconds that echo and reverb may ring on after an instrument ends

    def initialize
      @chains = {}
      @last_id = 0
    end

    def id_of(instrument_name) = @chains.fetch(instrument_name).id

    # Loads a song's instruments. The changes are heard at `time`.
    def load(song, time)
      old = @chains
      @chains = song.instruments.to_h { |name, instrument| [name, chain_for(instrument.devices, old[name])] }
      changes = @chains.flat_map { |name, chain| chain.changes_from(old[name], time) }
      changes + replaced(old).map { |chain| chain.release(time, TAIL) }
    end

    def clear(time)
      messages = @chains.values.map { |chain| chain.release(time, TAIL) }
      @chains = {}
      messages
    end

    private

    # Keeps the modules if only their settings changed, so the sound isn't cut.
    def chain_for(devices, old)
      return old.with(devices: devices) if old&.fits?(devices)

      @last_id += 1
      Chain.new(@last_id, devices)
    end

    def replaced(old)
      kept = @chains.values.map(&:id)
      old.values.reject { |chain| kept.include?(chain.id) }
    end
  end
end
