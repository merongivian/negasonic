# frozen_string_literal: true

module Negasonic
  module Code
    # Where the parts of Ruby's syntax tree are in a song's code, as [[line, column], [line, column]].
    # They count from 0, like the editor.
    class Places
      LISTED = %i[INTEGER SYM STR].freeze
      TAKE_NOTES = %i[alternate alt choose stack steps maybe every sometimes peek].freeze

      def initialize(lines)
        @lines = lines
      end

      def of(node)
        [position(node.first_lineno, node.first_column), position(node.last_lineno, node.last_column)]
      end

      # The first `size` characters.
      def start(node, size)
        line, column = of(node).first
        [[line, column], [line, column + size]]
      end

      # The line and the column of a call's dot, in bytes. It can be some lines after what it follows, with comments
      # between them.
      def dot(call)
        line = call.children.first.last_lineno
        column = call.children.first.last_column
        until (space = rest(line, column)[/\A\s*(?=[^\s#])/])
          line += 1
          column = 0
        end
        [line, column + space.bytesize]
      end

      # The line of a call's name.
      def name_line(call) = call.children.last ? dot(call).first : call.last_lineno

      # The call without what is before its dot.
      def from_dot(call) = [position(*dot(call)), of(call).last]

      # A block's `do` and `end`, or its { and }.
      def block_ends(block) = closes_with?(block, "}") ? ends(block, 1, 1) : ends(block, 2, 3)

      # From a call to its `do`, and its `end`. Without a block written there, it's only the call.
      def first_and_last(call, block_ends)
        opening, closing = block_ends
        opening ? [[of(call).first, opening.last], closing] : [of(call)]
      end

      # A list's [ and ]. The first can also be %i[, %w[ or a call's name and (.
      def list_ends(list)
        return ends(list, list.children.first.size + 1, 1) if takes_notes?(list)

        ends(list, percent?(list) ? 3 : 1, 1)
      end

      # Ruby doesn't keep the arguments apart when one is a splat, so then it is all of them.
      def argument_of(play, number)
        arguments = play.children.last
        arguments.type == :LIST ? arguments.children[number] : arguments
      end

      # The ( and ) of a call, if it has them.
      def call_ends(call, name)
        return [] unless character(call, name.size) == "("

        line, column = start(call, name.size).last
        [[[line, column], [line, column + 1]], finish(call, 1)]
      end

      # Ruby also calls the arguments of a call a list. That one starts where its first value does, or at a (.
      def list?(node)
        return true if takes_notes?(node)

        node.type == :LIST && of(node).first != of(node.children.first).first && ["[", "%"].include?(character(node))
      end

      # The numbers and names written in a list.
      def values_in(list)
        values = (takes_notes?(list) ? list.children.last : list).children
        values.compact.select { |node| LISTED.include?(node.type) }
      end

      def percent?(list) = character(list) == "%"

      private

      # alternate(60, 64) and maybe(60) are like lists too. every(cycle: 4, at: [2, 3]) has no notes, only options.
      def takes_notes?(node)
        name = node.children.first
        node.type == :FCALL && TAKE_NOTES.include?(name) && character(node, name.size) == "(" && !only_options?(node)
      end

      def only_options?(call)
        first, = call.children.last&.children
        first&.type == :HASH
      end

      def rest(line, column) = @lines[line - 1].byteslice(column..)

      def character(node, after = 0) = @lines[node.first_lineno - 1].byteslice(node.first_column + after)

      def ends(node, opening, closing) = [start(node, opening), finish(node, closing)]

      # The last `size` characters.
      def finish(node, size)
        line, column = of(node).last
        [[line, column - size], [line, column]]
      end

      def closes_with?(node, text) = @lines[node.last_lineno - 1].byteslice(0, node.last_column).end_with?(text)

      # Ruby counts columns in bytes, and the editor in UTF-16.
      def position(line, column)
        text = @lines[line - 1]
        [line - 1, text.ascii_only? ? column : text.byteslice(0, column).encode("UTF-16LE").bytesize / 2]
      end
    end
  end
end
