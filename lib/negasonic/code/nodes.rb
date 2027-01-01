# frozen_string_literal: true

module Negasonic
  module Code
    # Goes through Ruby's syntax tree of a song. It uses loops, and not methods that call themselves, because each dot
    # in a song is one level deeper, and in the browser Ruby only has room for some.
    module Nodes
      private

      def nodes_in(node) = node.children.grep(RubyVM::AbstractSyntaxTree::Node)

      # A node and everything inside it, in the order of the code.
      def all_nodes(node) = unfold(node) { |one| [[one], nodes_in(one)] }

      # Starts with something, and gives what it's made of, in order. The block gives what it found in each thing, and
      # what is left to look at.
      def unfold(first)
        found = []
        left = [first]
        until left.empty?
          here, inside = yield(left.pop)
          found.concat(here)
          left.concat(inside.reverse)
        end
        found
      end

      def name_of(node) = node.children.grep(Symbol).first
    end
  end
end
