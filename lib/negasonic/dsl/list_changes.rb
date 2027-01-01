# frozen_string_literal: true

module Negasonic
  module DSL
    # Lets the notes in the block of a change have the same changes as a play:
    # play(:c4, :e4).every(cycle: 4) { it.reverse.peek(at: 2, of: 2) { it + 12 } }
    # After any other list, they say that the play needs its parentheses.
    module ListChanges
      NEEDS_PLAY = "goes after a play, and the play needs parentheses: play(:c4, :e4)"
      private_constant :NEEDS_PLAY

      [*Change::CONDITIONS, :stack].each do |name|
        define_method(name) do |*arguments, **options, &block|
          ListChanges.change(self, Change.new(name, caller_locations, arguments, options, block))
        end
      end

      def self.change(notes, change)
        raise SongError, needs_play(change.name) unless Share.list?(notes) && notes.any?

        Chain.new { |whole| whole.apply(notes) }.add(change)
      end

      # A play without parentheses gives its changes to its last note, or to its list. Ruby doesn't know them there.
      def self.explain(error)
        notes = [Symbol, Numeric, Alternate, Maybe, UnfinishedChange]
        return error unless notes.any? { |kind| error.receiver.is_a?(kind) } && Chain.method_defined?(error.name)

        SongError.new(needs_play(error.name)).tap { |better| better.set_backtrace(error.backtrace) }
      end

      def self.needs_play(name) = "#{name} #{NEEDS_PLAY}.#{name}"
      private_class_method :needs_play

      Array.include(self)
    end
  end
end
