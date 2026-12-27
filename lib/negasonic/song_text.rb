# frozen_string_literal: true

module Negasonic
  # Knows where each note is written in a song's code, so that the editor can underline the notes
  # that are sounding.
  # Ruby tells which line and which call a `play` comes from, but not its column. Ruby's own syntax
  # tree has the columns, so this looks up one in the other.
  class SongText
    # One argument of a `play`. `call` is Ruby's number for that call, which grows along the code.
    Place = Data.define(:line, :call, :argument)

    # The place that called the DSL, from its `caller_locations`.
    def self.place(locations)
      location = locations.find { |caller| caller.path == "song" }
      Place.new(location.lineno, RubyVM::AbstractSyntaxTree.node_id_for_backtrace_location(location), 0)
    end

    def initialize(code)
      @lines = code.lines
      @plays = plays_in(RubyVM::AbstractSyntaxTree.parse(code)).group_by(&:first_lineno)
    end

    # Where each place starts and ends, as [[line, column], [line, column]]. They count from 0, like
    # the editor. It leaves out the lines where it can't tell which `play` is which.
    def ranges(places)
      places.group_by(&:line).values.map { |on_line| ranges_on_line(on_line) }.reduce({}, :merge)
    end

    private

    # Several plays on one line are in the same order in both.
    def ranges_on_line(places)
      calls = places.map(&:call).uniq.sort
      plays = plays_on(places.first.line)
      return {} if calls.size != plays.size

      play_of = calls.zip(plays).to_h
      places.to_h { |place| [place, range(argument(play_of[place.call], place.argument))] }
    end

    def plays_on(line) = @plays.fetch(line, []).sort_by(&:first_column)

    def plays_in(node)
      children = node.children.grep(RubyVM::AbstractSyntaxTree::Node).flat_map { |child| plays_in(child) }
      node.type == :FCALL && node.children.first == :play ? [node, *children] : children
    end

    # Ruby doesn't keep the arguments apart when one is a splat, so then it is all of them.
    def argument(play, number)
      arguments = play.children.last
      arguments.type == :LIST ? arguments.children[number] : arguments
    end

    def range(node)
      [position(node.first_lineno, node.first_column), position(node.last_lineno, node.last_column)]
    end

    # Ruby counts columns in bytes, and the editor in UTF-16.
    def position(line, column)
      [line - 1, @lines[line - 1].byteslice(0, column).encode("UTF-16LE").bytesize / 2]
    end
  end
end
