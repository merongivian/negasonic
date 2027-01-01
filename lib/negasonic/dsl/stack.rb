# frozen_string_literal: true

module Negasonic
  module DSL
    # Notes at the same time: stack(:c4, :e4). Like the other patterns, it takes the time of one note, and each of its
    # notes can be a list that splits that time.
    class Stack < Alternate
      # In a block after a play, its lists play together in each turn.
      def versions = 1
      def change(_version) = yield(Share.stack(@choices))

      def pick(turn) = Stack.new(@choices.map { |choice| Alternate.pick(choice, turn) })
    end
  end
end
