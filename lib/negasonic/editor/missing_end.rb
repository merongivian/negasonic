# frozen_string_literal: true

module Negasonic
  module Editor
    # Tells the editor whether a block that was just opened still needs its `end`.
    # It asks Ruby to read the song with one more `end` and without it. Ruby only reads it, and runs nothing.
    class MissingEnd
      # The last line of a call written on several lines, such as `} do`, which isn't Ruby by itself.
      ENDS_IN_DO = /\bdo\s*(\|[^|]*\|)?\s*\z/

      # `before` and `after` are the song's code on each side of the cursor.
      def initialize(before, after)
        @before = before
        @after = after
        @line = before[/.*\z/]
      end

      def here? = opens_a_block? && helps?(@before, @after)

      private

      def opens_a_block? = @line.match?(ENDS_IN_DO) || helps?(@line, "")

      def helps?(before, after) = mistakes("#{before}\nend\n#{after}") < mistakes("#{before}\n#{after}")

      # Ruby's message points at each mistake with a ^.
      def mistakes(code)
        RubyVM::InstructionSequence.compile(code)
        0
      rescue SyntaxError => e
        e.message.count("^")
      end
    end
  end
end
