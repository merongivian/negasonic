# frozen_string_literal: true

module Negasonic
  module DSL
    # What follows a play after a dot: play(:c4, :e4).every(cycle: 4) { it.reverse }.up(1)
    # A condition without a block is for the next change only: every(cycle: 4).reverse is every(cycle: 4) { it.reverse }
    # What a list can do is a change too, and always a complete one.
    class Chain
      # Everything that a list can do. Without to_ary and the like, because Ruby calls those by itself.
      OF_LISTS = Array.public_instance_methods - Object.public_instance_methods - %i[to_ary to_a to_h each]
      private_constant :OF_LISTS

      # `finish` gets each change once it is complete.
      def initialize(&finish)
        @finish = finish
        @waiting = []
      end

      [*OF_LISTS, *Change::BY_THE_SONG, :then, :synth, :fx].uniq.each do |name|
        define_method(name) do |*arguments, **options, &block|
          add(Change.new(name, caller_locations, arguments, options, block))
        end
      end

      def freeze(**) = raise(SongError, "freeze goes around a play: freeze(seed: 2) { play :c4, :e4 }")
      def each = raise(SongError, "each changes no notes. Use map: .map { it + 12 }")

      def add(change)
        @waiting << change
        return self if change.waiting?

        whole = nested(change.each? ? in_plays(*@waiting) : @waiting)
        @waiting = []
        @finish.call(whole)
      end

      def inspect = "a play"

      def check_finished
        raise @waiting.last.mistake if @waiting.any?
      end

      private

      def nested(changes) = changes.reverse.reduce { |inner, outer| outer.around(inner) }

      # After a phrase, with :each. What chooses notes does it in each play, and a sometimes is for all of them.
      def in_plays(*conditions, change)
        outer = conditions.take_while { |one| !one.chooses? }
        [*outer, nested([*conditions.drop(outer.size), change.for_notes]).in_each_play]
      end
    end
  end
end
