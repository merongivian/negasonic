# frozen_string_literal: true

module Negasonic
  module Editor
    # A picture of the notes of a cycle, or of all the cycles of a synth. browser/punchcard.js draws it, and the page
    # shows it under the code that asked for it.
    class Punchcard
      attr_reader :call

      # `call` is the song's cycle or with_synth.
      def initialize(call)
        @call = call
        @cycles = []
      end

      def add(cycle) = @cycles << cycle

      def empty? = steps.empty?

      # Its place, and every note that it could show, each one once. `ranges` has the pieces of code of the song's
      # calls.
      def to_h(ranges) = { line: last_line(ranges), notes: steps.map { |step| note(step) }.uniq }

      # The notes of a bar. The engine sends them a bar ahead.
      def boxes(number) = @cycles.flat_map { |cycle| cycle.boxes(number) }

      private

      # Worked out once, because a song can have thousands. By now it has all its cycles.
      def steps = @steps ||= @cycles.flat_map(&:possible_steps)

      # Where the code ends, or where it starts if its piece isn't known.
      def last_line(ranges)
        _, (line,) = ranges.fetch(@call) { return @call.line - 1 }.last
        line
      end

      # The length is in bars.
      def note(step) = { length: step.length.to_f, note: step.note, name: step.synth.note_name(step.note) }
    end
  end
end
