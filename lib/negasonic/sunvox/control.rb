# frozen_string_literal: true

module Negasonic
  module Sunvox
    # One setting of a SunVox module, such as a reverb's room size.
    # It knows the setting's number in SunVox, its default and its limits, and rejects values outside
    # them. Some values have names, such as the :saw of a waveform. The value chosen in a song is kept in Device.
    class Control
      attr_reader :name, :index, :range, :default, :names

      # `index` is its number in SunVox. `names` are those of its values, from the lowest one.
      def initialize(name, index, range, default, names = [])
        @name = name
        @index = index
        @range = range
        @default = default
        @names = names
      end

      # The number to send to SunVox, for a number or a name. true and false mean :on and :off.
      def check(value)
        name = { true => :on, false => :off }.fetch(value, value)
        number = names.index { |one| name == one } || value
        return number.round if fits?(number)

        raise SongError, "#{self.name} must be #{choices}, not #{value.inspect}"
      end

      def on_or_off? = names == %i[off on]

      # The same setting, with another name.
      def called(name) = Control.new(name, index, range, default, names)

      private

      # Between two values with names there is nothing.
      def fits?(number)
        number.is_a?(Numeric) && range.cover?(number) && (names.empty? || number == number.round)
      end

      def choices
        return "true, false, 1 or 0" if on_or_off?

        numbers = "a number from #{range.min} to #{range.max}"
        names.empty? ? numbers : "#{names.map(&:inspect).join(', ')} or #{numbers}"
      end
    end
  end
end
