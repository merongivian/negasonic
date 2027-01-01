# frozen_string_literal: true

module Negasonic
  # Decides which note plays when. This is what the browser talks to.
  #
  # `run` reads a song and switches to it right away, `tick` returns the notes that are due soon, and `stop`
  # ends the notes and lets the effects ring out. They return plain messages that say what SunVox
  # should do and at what time.
  # Something else has to carry them out: in the browser, that's browser/audio.js.
  class Engine
    LOOKAHEAD = 0.5 # seconds. Each cycle is sent this long before it starts
    FIRST_NOTE_DELAY = 0.3 # seconds
    CHANGE_DELAY = 0.2 # seconds. Sending the first notes takes a part of it
    TRACKS = 32 # SunVox can play this many notes at once

    def initialize
      @rack = Studio::Rack.new
      @number = 0
    end

    # Starts a song, or changes to it in the same place of the bar. If the code is wrong, nothing changes.
    # The block gives the time. It's asked once the song is read, because a big one can take longer than CHANGE_DELAY.
    # `again` keeps the random numbers of the last time, for a slider that moves.
    def run(code, again: false, &)
      srand(@seed = again ? @seed : Random.new_seed)
      { ok: true, **play(Code::SongReader.new(code), &) }
    rescue StandardError, ScriptError, SystemStackError => e
      mistake = Editor::Mistake.new(e)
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
      @number = 0
      [{ do: "stop" }, *@rack.clear(now)]
    end

    private

    def play(reader)
      song = reader.read
      assign_tracks(song.cycles)
      ranges = reader.text.ranges(song.calls)
      places = find_places(ranges)
      cards = song.cards(ranges)
      { messages: switch_to(song, song.devices_at(@number), yield), startsAt: @from, places: places,
        silent: song.cycles.empty?, punchcard: punchcard(cards), sliders: reader.text.sliders }
    end

    # What the page needs to draw them. `start` is when the first bar began, in seconds.
    def punchcard(cards) = { start: first_bar, bar: @song.cycle_length, cards: cards }

    # The number that tells the page which cycle a note is from.
    def assign_tracks(cycles)
      raise SongError, "That's #{cycles.size} cycles at once. SunVox can play #{TRACKS}." if cycles.size > TRACKS

      cycles.each_with_index { |cycle, number| cycle.track = number }
    end

    # Where the song's calls are written. `written` tells which of these places belong to a call.
    def find_places(ranges)
      places = ranges.values.flatten(1).uniq
      number_of = places.each_with_index.to_h
      @written = ranges.transform_values { |pieces| pieces.map { |piece| number_of[piece] } }
      places
    end

    def switch_to(song, devices, now)
      return change_to(song, devices, now) if @song

      @song = song
      @next_start = @from = now + FIRST_NOTE_DELAY
      @rack.load(devices, @from)
    end

    # Forgets the old song's notes that didn't start yet, and plays the new song from there. Until then the old one
    # goes on. It couldn't send its notes while the new one was read.
    def change_to(song, devices, now)
      last_notes = tick(now)
      @from = now + CHANGE_DELAY
      go_back_to_cycle_at(@from)
      @next_start = @from - ((@from - @next_start) / @song.cycle_length * song.cycle_length)
      @song = song
      [*last_notes, { do: "change", at: @from }, *@rack.load(devices, @from), *tick(now)]
    end

    # When the bars that the engine counts began.
    def first_bar = @next_start - (@number * @song.cycle_length)

    # Cycles are sent before they start, so the one that plays at `time` was sent already.
    def go_back_to_cycle_at(time)
      while @next_start > time && @number.positive?
        @number -= 1
        @next_start -= @song.cycle_length
      end
    end

    # After a long pause, such as a sleeping laptop, carry on from now instead of catching up.
    def skip_missed_cycles(now)
      return if now <= @next_start + @song.cycle_length

      missed = ((now - @next_start) / @song.cycle_length).ceil
      @number += missed
      @next_start += missed * @song.cycle_length
    end

    def next_cycle
      messages = [*starts, *@song.cycles.flat_map { |cycle| notes(cycle) }].select { |message| message[:at] >= @from }
      messages = [*@rack.changes(@next_start), *messages, *bars]
      @number += 1
      @next_start += @song.cycle_length
      messages
    end

    # Tells the editor which long cycles start over.
    def starts
      @song.cycles.select(&:call).group_by { |cycle| cycle.start_in(@number) }.except(nil).map do |start, cycles|
        { do: "start", at: @next_start + (start * @song.cycle_length), written: written(cycles.map(&:call)) }
      end
    end

    def notes(cycle)
      cycle.messages(@number, @next_start, @song.cycle_length).map do |message|
        { id: @rack.id_for(message[:synth], @next_start, message[:off]),
          **message.except(:synth, :calls), written: written(message[:calls]) }
      end
    end

    # What the punchcards show: this bar, and the ones before and after it.
    def bars
      numbers = [@number - 1, @number, @number + 1].reject(&:negative?)
      @song.punchcards.each_with_index.to_a.product(numbers).map do |(punchcard, card), number|
        { do: "bar", card: card, bar: number, notes: punchcard.boxes(number) }
      end
    end

    # The numbers of the places in the code that these calls are written in.
    def written(calls) = calls.flat_map { |call| @written.fetch(call, []) }.uniq
  end
end
