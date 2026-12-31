# frozen_string_literal: true

module Negasonic
  module Code
    # Knows where each call is written in a song's code, so that the editor can underline the code
    # behind the notes that are sounding.
    # Ruby tells which line and which call a `play` comes from, but not its column. Ruby's own syntax
    # tree has the columns, so this looks up one in the other.
    class SongText
      # A call made by the song, such as `cycle(every: 2)`. `id` is Ruby's number for it. For a `play`,
      # `argument` says which of its notes.
      Call = Data.define(:line, :name, :id, :argument)

      # A value in a list, such as the 60 in [60, 64]. `places` are its own, and those of the brackets around it.
      Listed = Data.define(:places)

      # They hold the parts of a song, and sound for as long as any note inside.
      BLOCKS = %i[with_synth with_fx cycle freeze].freeze

      # The song's calls that led to calling `method`, from its `caller_locations`, without the blocks around it.
      def self.calls(method, locations)
        call, *around = all_calls(method, locations)
        [call, *around.reject { |outer| BLOCKS.include?(outer.name) }].compact
      end

      def self.all_calls(method, locations)
        names = [method, *locations.map { |location| location.base_label.to_sym }]
        locations.zip(names).select { |location, _| location.path == "song" }.map do |location, name|
          Call.new(location.lineno, name, RubyVM::AbstractSyntaxTree.node_id_for_backtrace_location(location), nil)
        end
      end
      private_class_method :all_calls

      def initialize(code)
        @lines = code.lines
        @tree = RubyVM::AbstractSyntaxTree.parse(code)
        @places = Places.new(@lines)
        @lists = lists_in(@tree)
        @blocks = blocks_in(@tree)
        @nodes = calls_in(@tree).group_by { |node| [line_of(node), name_of(node)] }
      end

      # The pieces of code of each call, as [[line, column], [line, column]]. They count from 0, like
      # the editor. It leaves out calls with the same name on one line if it can't tell which is which.
      def ranges(code)
        listed, calls = code.partition { |piece| piece.is_a?(Listed) }
        same_name = calls.group_by { |call| [call.line, call.name] }
        same_name.map { |key, group| ranges_of(group, @nodes[key]) }
                 .reduce(listed.to_h { |value| [value, value.places] }, :merge)
      end

      def sliders = @sliders ||= Sliders.new(@tree, @places).to_a

      # The song's code, with the values in its lists as WrittenNotes: [60] becomes [WrittenNote.new(60, ...)].
      # Every line stays where it was.
      def with_written_notes
        lines = @lines.map(&:b)
        changes = @lists.flat_map { |list| changes_to(list) }
        changes.sort.reverse_each { |line, from, to, text| lines[line - 1][from...to] = text.b }
        lines.join.force_encoding("UTF-8")
      end

      private

      # Each change is [line, first column, last column, new text].
      def changes_to(list)
        return @places.values_in(list).map { |node| change_to(node) } unless @places.percent?(list)

        # %i[c4 e4] becomes [WrittenNote.new(:c4, ...), WrittenNote.new(:e4, ...),]
        [[list.first_lineno, list.first_column, list.first_column + 3, "["],
         *@places.values_in(list).map { |node| change_to(node, ",") },
         [list.last_lineno, list.last_column - 1, list.last_column, "]"]]
      end

      def change_to(node, after = "")
        places = [@places.of(node), *lists_around(node).flat_map { |list| @places.list_ends(list) }]
        written = "::Negasonic::Code::WrittenNote.new(#{node.children.first.inspect}, " \
                  "[::Negasonic::Code::SongText::Listed.new(#{places})])"
        [node.first_lineno, node.first_column, node.last_column, written + after]
      end

      def lists_around(node)
        first, last = @places.of(node)
        @lists.select { |list| @places.of(list).then { |from, to| (from <=> first) == -1 && (last <=> to) == -1 } }
      end

      def lists_in(node)
        inside = nodes_in(node).flat_map { |child| lists_in(child) }
        @places.list?(node) ? [node, *inside] : inside
      end

      def nodes_in(node) = node.children.grep(RubyVM::AbstractSyntaxTree::Node)

      def ranges_of(calls, nodes)
        ids = calls.map(&:id).uniq.sort
        return {} if ids.size != nodes&.size

        node_of = ids.zip(nodes).to_h
        calls.to_h { |call| [call, code_of(call, node_of[call.id])] }
      end

      def code_of(call, node)
        ends = block_ends(node)
        BLOCKS.include?(call.name) ? @places.first_and_last(node, ends) : [*pieces(node, call.argument), *ends]
      end

      def block_ends(call) = @blocks.key?(call.node_id) ? @places.block_ends(@blocks[call.node_id]) : []

      # The block that each call takes, by the call's number.
      def blocks_in(node)
        own = node.type == :ITER ? { node.children.first.node_id => node.children.last } : {}
        nodes_in(node).reduce(own) { |blocks, child| blocks.merge(blocks_in(child)) }
      end

      # The calls in the order in which Ruby numbers them: those with a receiver, like `notes.each`,
      # come after their block, and the others before it.
      def calls_in(node)
        call, block = node.type == :ITER ? node.children : [node, nil]
        inside = [*call.children, block].grep(RubyVM::AbstractSyntaxTree::Node).flat_map { |child| calls_in(child) }
        case call.type
        when :CALL then [*inside, call]
        when :FCALL, :VCALL then [call, *inside]
        else inside
        end
      end

      def name_of(node) = node.children.grep(Symbol).first

      # The line of the name, because the receiver can start on an earlier one.
      def line_of(node) = node.type == :CALL && !node.children.last ? node.last_lineno : node.first_lineno

      def pieces(node, argument)
        return outside_lists(node) unless argument

        name = name_of(node)
        [@places.start(node, name.size), *outside_lists(argument_of(node, argument)), *@places.call_ends(node, name)]
      end

      # What a list holds is underlined piece by piece, so [60, 64].each is only .each
      def outside_lists(node)
        lists = makes_notes?(node) ? [] : lists_in(node)
        return [@places.of(node)] if lists.empty?
        return [[@places.of(node.children.first).last, @places.of(node).last]] if node.type == :CALL

        lists.all? { |list| @places.values_in(list).empty? } ? [@places.of(node)] : []
      end

      # A call such as chord(note, name) makes notes of its own, so its lists aren't the notes.
      def makes_notes?(node) = node.type == :FCALL && !@places.list?(node)

      # Ruby doesn't keep the arguments apart when one is a splat, so then it is all of them.
      def argument_of(play, number)
        arguments = play.children.last
        arguments.type == :LIST ? arguments.children[number] : arguments
      end
    end
  end
end
