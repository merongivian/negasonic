# frozen_string_literal: true

require "delegate"

module Negasonic
  module Code
    # A value from a list in the song, such as the 60 in [60, 64], that knows where it is written. The editor
    # can then underline it, wherever the song takes it before playing it.
    # Everywhere else it works like the value itself. Adding to it keeps its place: 60 + 12 is still that 60.
    class WrittenNote < SimpleDelegator
      # The value itself, also for every value in a list.
      def self.plain(value)
        case value
        when WrittenNote then value.__getobj__
        when Array then value.map { |one| plain(one) }
        else value
        end
      end

      # The pieces of code a value comes from. Values that aren't from a list have none.
      def self.code(value)
        case value
        when WrittenNote then value.code
        when Array then value.flat_map { |one| code(one) }
        else []
        end
      end

      # What SongText needs to find each piece.
      attr_reader :code

      def initialize(value, code)
        super(WrittenNote.plain(value))
        @code = code | WrittenNote.code(value)
      end

      def +(other) = WrittenNote.new(__getobj__ + other, code)
      def -(other) = WrittenNote.new(__getobj__ - other, code)

      # Ruby asks for this when the other number comes first: 12 + note
      def coerce(number) = [WrittenNote.new(number, code), __getobj__]

      def is_a?(type) = super || __getobj__.is_a?(type)
    end
  end
end
