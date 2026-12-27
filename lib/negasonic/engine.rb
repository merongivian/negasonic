# frozen_string_literal: true

module Negasonic
  # Decides which note plays when. This is what the browser talks to.
  #
  # `run` reads a song and switches to it, `tick` returns the notes that are due soon, and `stop`
  # ends everything. They return plain messages that say what SunVox should do and at what time.
  # Something else has to carry them out: in the browser, that's browser/audio.js.
  class Engine
    LOOKAHEAD = 0.5 # seconds. Each cycle is sent this long before it starts
    FIRST_NOTE_DELAY = 0.3 # seconds
    TRACKS = 32 # SunVox can play this many cycles at once

    def initialize
      @rack = Rack.new
    end

    # Switches to a new song at the start of the next cycle. If the code is wrong, nothing changes.
    def run(code, now)
      song = SongReader.new(code).read
      assign_tracks(song.cycles)
      restart(now) unless @song
      @song = song
      { ok: true, messages: @rack.load(song, @next_start), startsAt: @next_start,
        instruments: song.instruments.keys.map(&:to_s) }
    rescue StandardError, ScriptError, SystemStackError => e
      { ok: false, error: explain(e), line: SongReader.line_of(e) }
    end

    def tick(now)
      return [] unless @song

      skip_missed_cycles(now)
      messages = []
      messages.concat(next_cycle) while @next_start < now + LOOKAHEAD
      messages
    end

    def stop
      @song = nil
      [{ do: "stop" }, *@rack.clear]
    end

    private

    # Ruby's own error, with its "Did you mean?" but without pieces of this library's code.
    def explain(error)
      error.detailed_message(highlight: false, error_highlight: false).lines.first(4).join.strip
    end

    def assign_tracks(cycles)
      raise SongError, "That's #{cycles.size} cycles at once. SunVox can play #{TRACKS}." if cycles.size > TRACKS

      cycles.each_with_index { |cycle, track| cycle.track = track }
    end

    def restart(now)
      @number = 0
      @next_start = now + FIRST_NOTE_DELAY
    end

    # After a long pause, such as a sleeping laptop, carry on from now instead of catching up.
    def skip_missed_cycles(now)
      return if now <= @next_start + @song.cycle_length

      missed = ((now - @next_start) / @song.cycle_length).ceil
      @number += missed
      @next_start += missed * @song.cycle_length
    end

    def next_cycle
      messages = @song.instruments.flat_map { |name, instrument| notes(@rack.id_of(name), instrument) }
      @number += 1
      @next_start += @song.cycle_length
      messages
    end

    def notes(chain_id, instrument)
      instrument.cycles.flat_map do |cycle|
        cycle.messages(@number, @next_start, @song.cycle_length).map { |message| { id: chain_id, **message } }
      end
    end
  end
end
