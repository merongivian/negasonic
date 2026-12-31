# frozen_string_literal: true

module Negasonic
  module DSL
    # A number that the page draws a slider for. See Code::Sliders.
    module Slider
      # The number itself: steps(:c4, :e4, of: slider(2)). Its limits are only for the page: slider(2, 1..32)
      def slider(number = nil, *limits)
        raise SongError, "slider needs a number, such as slider(2)" unless number in Integer | Float

        check_limits(number, limits) if limits.any?
        number
      end

      private

      def check_limits(number, limits)
        range = limits.first
        unless limits.one? && limits?(range)
          raise SongError, "The limits of a slider go from the lowest to the highest, such as slider(2, 1..16)"
        end
        return if range.cover?(number)

        raise SongError, "This slider starts at #{number}, outside its limits, #{range}"
      end

      def limits?(range)
        return false unless range.is_a?(Range) && !range.exclude_end?

        ends = [range.begin, range.end]
        ends.all? { |one| one in Integer | Float } && ends.first < ends.last
      end
    end
  end
end
