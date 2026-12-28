# frozen_string_literal: true

module Negasonic
  # Turns the code in the editor into a Song.
  # It protects the page from the code: it stops endless loops and turns `exit` into a mistake.
  class SongReader
    MOST_STEPS = 300_000

    def initialize(code)
      @code = code
    end

    # Some code needs the real values of a list, and fails with a WrittenNote. Then it runs as it was written,
    # which also gives the right message if the mistake is in the song.
    def read
      run(SongText.new(@code).with_written_notes)
    rescue StandardError, ScriptError, SystemStackError
      run(@code)
    end

    private

    def run(code)
      @steps = 0
      song = DSL::Song.new
      watch.enable { song.instance_eval(code, "song", 1) }
      song
    rescue SystemExit => e
      raise SongError, "A song can't use exit. Press Stop to end it.", e.backtrace
    end

    # Nothing can interrupt Ruby in the browser, so an endless loop has to stop itself.
    def watch
      TracePoint.new(:line, :b_call) do
        @steps += 1
        raise SongError, "This code never finishes. Is there an endless loop?" if @steps > MOST_STEPS
      end
    end
  end
end
