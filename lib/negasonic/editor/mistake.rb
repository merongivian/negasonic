# frozen_string_literal: true

module Negasonic
  module Editor
    # An error in a song, as the editor shows it: what went wrong, and on which line.
    # It keeps Ruby's own words, with its "Did you mean?", but not what only makes sense in a terminal.
    class Mistake
      TERMINAL_COLORS = /\e\[[\d;]*m/
      LINE = /\bsong:(\d+)/
      # Ruby shows syntax errors as the line of code, with an arrow and the reason under it.
      SYNTAX_ERROR = /^> *(?<line>\d+) \|.*\n *\| *\^~* (?<reason>.+)$/

      def initialize(error)
        @error = error
        @details = error.detailed_message(highlight: false, error_highlight: false).gsub(TERMINAL_COLORS, "")
        @syntax_error = SYNTAX_ERROR.match(@details)
      end

      def message
        return "#{@syntax_error[:reason]} (SyntaxError)" if @syntax_error

        @details.lines.first(4).join.strip
      end

      # The line of the song, if it is known.
      def line
        return @syntax_error[:line].to_i if @syntax_error

        [@details, *@error.backtrace].filter_map { |text| text[LINE, 1] }.first&.to_i
      end
    end
  end
end
