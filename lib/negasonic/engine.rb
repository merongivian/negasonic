# frozen_string_literal: true

module Negasonic
  # Decides which note plays when. This is what the browser talks to.
  #
  # `run` reads a song and switches to it, `tick` returns the notes that are due soon, and `stop`
  # ends the notes and lets the effects ring out. They return plain messages that say what SunVox
  # should do and at what time.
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
      reader = SongReader.new(code)
      song = reader.read
      assign_tracks(song.cycles)
      restart(now) unless @song
      switch_to(song, reader.text)
    rescue StandardError, ScriptError, SystemStackError => e
      mistake = Mistake.new(e)
      { ok: false, error: mistake.message, line: mistake.line }
    end

    def tick(now)
      return [] unless @song

      skip_missed_cycles(now)
      messages = []
      messages.concat(next_cycle) while @next_start < now + LOOKAHEAD
      messages
    end

    def stop(now)
      @song = nil
      [{ do: "stop" }, *@rack.clear(now)]
    end

    private

    def assign_tracks(cycles)
      raise SongError, "That's #{cycles.size} cycles at once. SunVox can play #{TRACKS}." if cycles.size > TRACKS

      cycles.each_with_index { |cycle, track| cycle.track = track }
    end

    def switch_to(song, text)
      @song = song
      ranges = text.ranges(song.calls)
      places = ranges.values.flatten(1).uniq
      number_of = places.each_with_index.to_h
      @written = ranges.transform_values { |pieces| pieces.map { |piece| number_of[piece] } }
      { ok: true, messages: @rack.load(song.devices, @next_start), startsAt: @next_start, places: places,
        silent: song.cycles.empty? }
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
      messages = [*starts, *@song.cycles.flat_map { |cycle| notes(cycle) }]
      @number += 1
      @next_start += @song.cycle_length
      messages
    end

    # Tells the editor which blocks start over.
    def starts
      blocks = @song.cycles.select { |cycle| cycle.starts_in?(@number) }.flat_map(&:blocks)
      blocks.empty? ? [] : [{ do: "start", at: @next_start, written: written(blocks) }]
    end

    def notes(cycle)
      cycle.messages(@number, @next_start, @song.cycle_length).map do |message|
        calls = message[:calls].reject(&:block?)
        { id: @rack.id_of(message[:synth]), **message.except(:synth, :calls), written: written(calls) }
      end
    end

    # The numbers of the places in the code that these calls are written in.
    def written(calls) = calls.flat_map { |call| @written.fetch(call, []) }.uniq
  end
end
