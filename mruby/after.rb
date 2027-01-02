# What works in another way in mruby.
module Negasonic
  module Code
    # Each call knows which one it is in the text, also if others with its name never ran.
    class SongText
      def self.all_calls(method, locations)
        made = []
        locations.each_with_index do |location, number|
          next unless location.call

          name = number.zero? ? method : locations[number - 1].base_label.to_sym
          made << Call.new(location.lineno, name, [*location.call, location.blocks], nil)
        end
        made
      end

      def ranges(code)
        listed, calls = code.partition { |piece| piece.is_a?(Listed) }
        found = calls.select { |call| @nodes.key?(call.id) }.to_h { |call| [call, code_of(call, @nodes[call.id])] }
        found.merge(listed.to_h { |value| [value, value.places] })
      end

      def initialize(code)
        @lines = code.lines
        @tree = RubyVM::AbstractSyntaxTree.parse(code)
        @places = Places.new(@lines)
        @lists = lists_in(@tree)
        @blocks = blocks_in(@tree)
        @nodes = all_nodes(@tree).select(&:call_id).to_h { |node| [node.call_id, node] }
      end
    end

    class Places
      # A character above U+FFFF, such as an emoji, counts as two in the editor.
      def position(line, column)
        text = @lines[line - 1]
        [line - 1, text.ascii_only? ? column : text.byteslice(0, column).chars.sum { |one| one.bytesize == 4 ? 2 : 1 }]
      end
    end

    class SongReader
      # Of mruby's instructions, also those inside a play. A song with 200 plays takes 700,000.
      MOST_INSTRUCTIONS = 10_000_000

      def watch(&)
        SongSyntax.limit(MOST_INSTRUCTIONS, SongError.new("This code never finishes. Is there an endless loop?"), &)
      rescue SyntaxError
        SongText.new(@code) # has a better message
        raise
      end
    end
  end
end
