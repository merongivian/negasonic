# frozen_string_literal: true

module Negasonic
  module Code
    # The sliders of a song, which the page draws: play steps(:c4, :e4, of: slider(2)). It reads them from Ruby's syntax
    # tree, because that has where each one is, and what its number is for.
    class Sliders
      include Nodes

      NUMBERS = %i[INTEGER FLOAT].freeze

      def initialize(tree, places)
        @tree = tree
        @places = places
      end

      # `at` is where the word starts, and `number` where its number is.
      def to_a = unfold([@tree, SliderLimits.new]) { |node, around| found_in(node, around) }

      private

      # The sliders that a node is, and the nodes inside it, each with what is around it.
      def found_in(node, around)
        return [sliders(node, around), []] if slider?(node)

        inside = case node.type
                 when :FCALL, :CALL, :OPCALL then in_call(node, around)
                 when :HASH then in_options(node, around)
                 when :ITER then in_block(node, around)
                 else nodes_in(node).product([around])
                 end
        [[], inside]
      end

      def in_call(node, around)
        *receiver, arguments = node.children
        names = arguments ? names_in(arguments) : []
        call = SliderLimits.new(synth: around.synth, call: name_of(node), names: names)
        [*nodes(receiver).product([around]), *nodes([arguments]).product([call])]
      end

      def in_options(node, around)
        options = nodes_in(node).flat_map { |list| options_in(list) }.to_h
        numbers = options.transform_values { |value| number_in(value) }
        options.map { |name, value| [value, around.with(options: [*around.options, name], numbers: numbers)] }
      end

      # The names and values of a list such as `cycle: 4, at: 2`.
      def options_in(list) = list.children.compact.each_slice(2).map { |name, value| [name.children.first, value] }

      # In the block of a synth, attack and release are those of its synth.
      def in_block(node, around)
        call, block = node.children
        synth = name_of(call) == :synth ? names_in(nodes_in(call).last).first : around.synth
        [[call, around], [block, SliderLimits.new(synth: synth)]]
      end

      def sliders(node, around)
        written, range = node.children.last.children
        mistake(node, "Write the number in the slider, such as slider(2)") unless number?(written)
        value = written.children.first
        limits = range ? own_limits(node, range, around) : around.for(value)
        [{ at: @places.of(node).first, number: @places.of(written), value: value,
           min: limits.min, max: limits.max, step: step(value, limits, around) }]
      end

      def own_limits(node, range, around)
        unless range.type == :DOT2 && range.children.all? { |one| number?(one) }
          mistake(node, "Write the numbers of its limits in the slider, such as slider(2, 1..16)")
        end
        around.check(Range.new(*range.children.map { |one| one.children.first }))
      rescue SongError => e
        mistake(node, e.message)
      end

      # Moving it writes another number over the one that is there.
      def mistake(node, message) = raise(SongError, message, ["song:#{node.first_lineno}:in 'slider'"])

      # Whole numbers, or smoothly if one of them has decimals.
      def step(value, limits, around)
        !around.whole? && [value, limits.min, limits.max].any?(Float) ? 0.01 : 1
      end

      def number?(node) = NUMBERS.include?(node&.type)

      def slider?(node) = node.type == :FCALL && name_of(node) == :slider

      # The number of an option, also if it has a slider.
      def number_in(node)
        node = node.children.last&.children&.first if node && slider?(node)
        node.children.first if node&.type == :INTEGER
      end

      def names_in(list)
        nodes_in(list).select { |node| node.type == :SYM }.map { |node| node.children.first }
      end

      def nodes(children) = children.grep(RubyVM::AbstractSyntaxTree::Node)
    end
  end
end
