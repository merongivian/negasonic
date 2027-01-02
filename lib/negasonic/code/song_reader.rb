# frozen_string_literal: true

module Negasonic
  module Code
    # Turns the code in the editor into a Song.
    # It protects the page from the code: it stops endless loops and turns `exit` into a mistake.
    class SongReader
      MOST_STEPS = 300_000

      def initialize(code)
        @code = code
      end

      def text = @text ||= SongText.new(@code)

      # Some mistakes only show in the text, and they have to show before the song changes.
      def read
        read_song.tap do
          text.check_lost_changes
          text.sliders
        end
      end

      private

      # Some code needs the real values of a list, and fails with a WrittenNote. Then it runs as it was written,
      # which also gives the right message if the mistake is in the song.
      def read_song
        run(text.with_written_notes)
      rescue StandardError, ScriptError, SystemStackError
        run(@code)
      end

      def run(code)
        song = DSL::Song.new
        watch do
          song.instance_eval(code, "song", 1)
          song.finish
        end
        song
      rescue NameError => e
        raise DSL::ListChanges.explain(e)
      rescue SystemExit => e
        mistake = SongError.new("A song can't use exit. Press Stop to end it.")
        mistake.set_backtrace(e.backtrace)
        raise mistake
      end

      # Nothing can interrupt Ruby in the browser, so an endless loop has to stop itself.
      # It only counts the steps of the song's own code, because counting the library's makes everything slow.
      def watch(&)
        steps = 0
        guard = TracePoint.new(:line, :b_call) do
          steps += 1
          raise SongError, "This code never finishes. Is there an endless loop?" if steps > MOST_STEPS
        end
        when_compiled { |song| guard.enable(target: song) }.enable(&)
      ensure
        guard.disable
      end

      # Ruby compiles the song just before it runs it.
      def when_compiled
        TracePoint.new(:script_compiled) do |event|
          script = event.instruction_sequence
          yield script if script.path == "song" && script.trace_points.any? # an empty song has none
        end
      end
    end
  end
end
