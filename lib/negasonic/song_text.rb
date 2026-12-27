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

    # The song's calls that led to calling `method`, from its `caller_locations`.
    def self.calls(method, locations)
      names = [method, *locations.map { |location| location.base_label.to_sym }]
      locations.zip(names).select { |location, _| location.path == "song" }.map do |location, name|
        Call.new(location.lineno, name, RubyVM::AbstractSyntaxTree.node_id_for_backtrace_location(location), nil)
      end
    end

    def initialize(code)
      @lines = code.lines
      @nodes = calls_in(RubyVM::AbstractSyntaxTree.parse(code)).group_by { |node| [line_of(node), name_of(node)] }
    end

    # The pieces of code of each call, as [[line, column], [line, column]]. They count from 0, like
    # the editor. It leaves out calls with the same name on one line if it can't tell which is which.
    def ranges(calls)
      same_name = calls.group_by { |call| [call.line, call.name] }
      same_name.map { |key, group| ranges_of(group, @nodes[key]) }.reduce({}, :merge)
    end

    private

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
      argument ? [name_range(node), range(argument_of(node, argument))] : [range(node)]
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
