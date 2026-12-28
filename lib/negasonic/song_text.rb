# frozen_string_literal: true

module Negasonic
  # Knows where each call is written in a song's code, so that the editor can underline the code
  # behind the notes that are sounding.
  # Ruby tells which line and which call a `play` comes from, but not its column. Ruby's own syntax
  # tree has the columns, so this looks up one in the other.
  class SongText
    # A call made by the song, such as `cycle(every: 2)`. `id` is Ruby's number for it. For a `play`,
    # `argument` says which of its notes.
    Call = Data.define(:line, :name, :id, :argument)

    # A value in a list, such as the 60 in [60, 64].
    Listed = Data.define(:range)
    LISTED = %i[INTEGER SYM STR].freeze

    # The song's calls that led to calling `method`, from its `caller_locations`.
    def self.calls(method, locations)
      names = [method, *locations.map { |location| location.base_label.to_sym }]
      locations.zip(names).select { |location, _| location.path == "song" }.map do |location, name|
        Call.new(location.lineno, name, RubyVM::AbstractSyntaxTree.node_id_for_backtrace_location(location), nil)
      end
    end

    def initialize(code)
      @lines = code.lines
      @tree = RubyVM::AbstractSyntaxTree.parse(code)
      @nodes = calls_in(@tree).group_by { |node| [line_of(node), name_of(node)] }
    end

    # The pieces of code of each call, as [[line, column], [line, column]]. They count from 0, like
    # the editor. It leaves out calls with the same name on one line if it can't tell which is which.
    def ranges(code)
      listed, calls = code.partition { |piece| piece.is_a?(Listed) }
      same_name = calls.group_by { |call| [call.line, call.name] }
      same_name.map { |key, group| ranges_of(group, @nodes[key]) }
               .reduce(listed.to_h { |value| [value, [value.range]] }, :merge)
    end

    # The song's code, with the values in its lists as WrittenNotes: [60] becomes [WrittenNote.new(60, ...)].
    # Every line stays where it was.
    def with_written_notes
      lines = @lines.map(&:b)
      changes = lists_in(@tree).flat_map { |list| changes_to(list) }
      changes.sort.reverse_each { |line, from, to, text| lines[line - 1][from...to] = text.b }
      lines.join.force_encoding("UTF-8")
    end

    private

    # Each change is [line, first column, last column, new text].
    def changes_to(list)
      return values_in(list).map { |node| change_to(node) } unless percent?(list)

      # %i[c4 e4] becomes [WrittenNote.new(:c4, ...), WrittenNote.new(:e4, ...),]
      [[list.first_lineno, list.first_column, list.first_column + 3, "["],
       *values_in(list).map { |node| change_to(node, ",") },
       [list.last_lineno, list.last_column - 1, list.last_column, "]"]]
    end

    def percent?(list) = @lines[list.first_lineno - 1].byteslice(list.first_column) == "%"

    def values_in(list) = list.children.compact.select { |node| LISTED.include?(node.type) }

    def change_to(node, after = "")
      written = "::Negasonic::WrittenNote.new(#{node.children.first.inspect}, " \
                "[::Negasonic::SongText::Listed.new(#{range(node)})])"
      [node.first_lineno, node.first_column, node.last_column, written + after]
    end

    # Ruby also calls the arguments of a call a list, but that one starts at its first value, without a bracket.
    def lists_in(node)
      inside = nodes_in(node).flat_map { |child| lists_in(child) }
      list = node.type == :LIST && range(node).first != range(node.children.first).first
      list ? [node, *inside] : inside
    end

    def nodes_in(node) = node.children.grep(RubyVM::AbstractSyntaxTree::Node)

    def ranges_of(calls, nodes)
      ids = calls.map(&:id).uniq.sort
      return {} if ids.size != nodes&.size

      node_of = ids.zip(nodes).to_h
      calls.to_h { |call| [call, pieces(node_of[call.id], call.argument)] }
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
      argument ? [name_range(node), *outside_lists(argument_of(node, argument))] : outside_lists(node)
    end

    # What a list holds is underlined piece by piece, so [60, 64].each is only .each
    def outside_lists(node)
      lists = lists_in(node)
      return [range(node)] if node.type == :FCALL || lists.empty?
      return [[range(node.children.first).last, range(node).last]] if node.type == :CALL

      lists.all? { |list| values_in(list).empty? } ? [range(node)] : []
    end

    def name_range(node)
      line, column = range(node).first
      [[line, column], [line, column + name_of(node).size]]
    end

    def range(node)
      [position(node.first_lineno, node.first_column), position(node.last_lineno, node.last_column)]
    end

    # Ruby doesn't keep the arguments apart when one is a splat, so then it is all of them.
    def argument_of(play, number)
      arguments = play.children.last
      arguments.type == :LIST ? arguments.children[number] : arguments
    end

    # Ruby counts columns in bytes, and the editor in UTF-16.
    def position(line, column)
      [line - 1, @lines[line - 1].byteslice(0, column).encode("UTF-16LE").bytesize / 2]
    end
  end
end
