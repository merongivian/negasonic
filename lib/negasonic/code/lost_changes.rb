# frozen_string_literal: true

module Negasonic
  module Code
    # Finds the changes that Ruby would leave out without a word, such as the block in
    # play(:c4).plus(12) { it.reverse }. Only its syntax tree has them, because they never run, or nothing gets what
    # they give back.
    class LostChanges
      NO_BLOCK = %i[plus minus up down reverse rotate shuffle sample first last take drop compact flatten synth].freeze
      CHOICES = %i[alternate alt choose stack maybe].freeze
      TAKE_CHANGES = [*DSL::Change::BY_THE_SONG, :then, :play].freeze
      # These give back a new list, and leave the one that they get as it was.
      NEW_LISTS = [*NO_BLOCK, *TAKE_CHANGES, :repeat, :map, :select, :reject, :*, :+, :-].freeze
      # These can also go around plays.
      AROUND = %i[plus minus up down repeat synth].freeze
      PLAYS = %i[play cycle synth].freeze
      VALUES = %i[INTEGER FLOAT SYM STR].freeze
      ONLY_LAST = "Only the last line of this block counts. Put them in one, such as it.reverse.plus(12)"
      NO_CHANGE = "This block does nothing. It needs a change, such as { it.reverse }, or a play, such as { play :c4 }"
      USE_THEN = "takes no block. For what comes after it, use then: .then { it.reverse }"
      private_constant :NO_BLOCK, :CHOICES, :TAKE_CHANGES, :NEW_LISTS, :AROUND, :PLAYS, :VALUES, :ONLY_LAST,
                       :NO_CHANGE, :USE_THEN

      def initialize(tree, places)
        @tree = tree
        @places = places
      end

      # `in_play` is whether it's in a block of a play.
      def check(node = @tree, in_play: false)
        if node.type == :ITER
          check_block(*node.children, in_play)
          in_play ||= call_of?(start_of(node), [:play])
        end
        nodes_in(node).each { |inside| check(inside, in_play: in_play) }
      end

      private

      def check_block(call, block, in_play)
        name = name_of(call)
        check_no_block(call, block) if call.type == :CALL && (in_play || !around_plays?(call))
        check_lines(call, block) if TAKE_CHANGES.include?(name) || around_plays?(call)
      end

      def check_no_block(call, block)
        name = name_of(call)
        return unless NO_BLOCK.include?(name)

        mistake(@places.name_line(call), play_in?(block) ? DSL::Changes::PLAY_INSIDE : "#{name} #{USE_THEN}")
      end

      def play_in?(node)
        call_of?(node, PLAYS) || nodes_in(node).any? { |inside| play_in?(inside) }
      end

      # As in every(cycle: 2).plus(12) { play :c4 }
      def around_plays?(call)
        AROUND.include?(name_of(call)) && call_of?(start_of(call), [*AROUND, *DSL::Change::BY_THE_SONG])
      end

      def call_of?(node, names) = %i[FCALL VCALL].include?(node.type) && names.include?(name_of(node))

      def check_lines(call, block)
        names, arguments, body = block.children
        return mistake(call.last_lineno, NO_CHANGE) if value?(body)
        return unless arguments && body&.type == :BLOCK

        lost = body.children[...-1].find { |line| lost?(line, names.first) }
        mistake(lost.first_lineno, ONLY_LAST) if lost
      end

      def lost?(line, notes) = calls_in(line).any? { |call| makes_list?(call, notes) }

      # The call of a line, or those that an `if` chooses from.
      def calls_in(line)
        case line&.type
        when :IF, :UNLESS then nodes_in(line).drop(1).flat_map { |branch| calls_in(branch) }
        when :ITER then [line.children.first]
        else [*line]
        end
      end

      # Whether a call makes a list from the notes of the block, which are in the variable `notes`.
      def makes_list?(call, notes)
        case call.type
        when :CALL, :OPCALL then NEW_LISTS.include?(name_of(call)) && notes?(start_of(call), notes)
        when :FCALL then CHOICES.include?(name_of(call)) && uses?(call, notes)
        end
      end

      # What a chain of calls starts with.
      def start_of(node)
        node = node.children.first while %i[CALL OPCALL ITER].include?(node.type)
        node
      end

      def notes?(node, notes) = node.type == :DVAR && node.children.first == notes

      def uses?(node, notes) = notes?(node, notes) || nodes_in(node).any? { |inside| uses?(inside, notes) }

      def value?(node)
        VALUES.include?(node&.type) || (node&.type == :LIST && nodes_in(node).all? { |one| value?(one) })
      end

      def mistake(line, message) = raise(SongError, message, ["song:#{line}:in 'block'"])

      def name_of(node) = node.children.grep(Symbol).first

      def nodes_in(node) = node.children.grep(RubyVM::AbstractSyntaxTree::Node)
    end
  end
end
