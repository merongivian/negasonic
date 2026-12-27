# frozen_string_literal: true

module Negasonic
  # Turns the code in the editor into a Song.
  # It protects the page from the code: it stops endless loops and turns `exit` into a mistake.
  class SongReader
    MOST_STEPS = 300_000

    def initialize(code)
      @code = code
      @steps = 0
    end

    def read
      song = DSL::Song.new
      watch.enable { song.instance_eval(@code, "song", 1) }
      song
    rescue SystemExit => e
      raise SongError, "A song can't use exit. Press Stop to end it.", e.backtrace
    end

    private

    # Nothing can interrupt Ruby in the browser, so an endless loop has to stop itself.
    def watch
      TracePoint.new(:line, :b_call) do
        @steps += 1
        raise SongError, "This code never finishes. Is there an endless loop?" if @steps > MOST_STEPS
      end
    end
  end
end
