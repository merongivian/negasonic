# frozen_string_literal: true

module Negasonic
  module DSL
    # The ones that `at` picks out of a group, counted from 1: at: 2, at: [1, 3] or at: 1..3. Without it, all of them.
    # How big the group is comes from another option of the song, such as cycle: 4. `name` is that option's.
    class Selection
      def initialize(at, name, size)
        raise SongError, "#{name} must be a whole number, such as #{name}: 4" unless size.is_a?(Integer) && size >= 1

        @at = at.nil? ? (1..size) : at
        @name = name
        @size = size
      end

      def numbers
        raise SongError, "at is empty. A range goes from the lowest to the highest, such as at: 1..3" if empty?
        return [*@at].uniq if inside?

        raise SongError, "at must be from 1 to #{@size}, in whole numbers, because you wrote #{@name}: #{@size}"
      end

      private

      def range? = @at.is_a?(Range)

      def empty? = @at == [] || (range? && whole?(@at.begin) && @at.none?)

      def inside?
        return whole?(@at.begin) && (1..@size).cover?(@at) if range?

        [*@at].all? { |number| whole?(number) }
      end

      def whole?(number) = number.is_a?(Integer) && number.between?(1, @size)
    end
  end
end
