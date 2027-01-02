# frozen_string_literal: true

module Negasonic
  module DSL
    # Lets the notes in the block of a change have the same changes as a play:
    # play(:c4, :e4).every(cycle: 4) { it.reverse.peek(at: 2, of: 2) { it + 12 } }
    # After any other list, they say that the play needs its parentheses.
    module ListChanges
      NEEDS_PLAY = "goes after a play, and the play needs parentheses: play(:c4, :e4)"
      private_constant :NEEDS_PLAY

      [*Change::CONDITIONS, :stack, :expand].each do |name|
        define_method(name) do |*arguments, **options, &block|
          ListChanges.change(self, Change.new(name, caller_locations, arguments, options, block))
        end
      end

      # Another synth for these notes: play(:c4, :e4).every(cycle: 4) { it.synth(:fm) }
      def synth(...)
        raise SongError, ListChanges.needs_play(:synth) unless Share.list?(self) && any?

        map { |share| share.synth(...) }
      end

      # More effects for them: play(:c4, :e4).every(cycle: 4) { it.fx(:reverb) }
      def fx(...)
        raise SongError, ListChanges.needs_play(:fx) unless Share.list?(self) && any?

        map { |share| share.fx(...) }
      end

      def self.change(notes, change)
        raise SongError, needs_play(change.name) unless Share.list?(notes) && notes.any?

        Chain.new { |whole| whole.apply(notes) }.add(change)
      end

      # A play without parentheses gives its changes to its last note, or to its list. Ruby doesn't know them there.
      # In a block, there can also be no notes before them: every(cycle: 2) { reverse }
      def self.explain(error)
        return error unless Chain.method_defined?(error.name)

        message = case error.receiver
                  when Song then needs_notes(error.name)
                  when Symbol, Numeric, Alternate, Maybe, UnfinishedChange, Phrase then needs_play(error.name)
                  else return error
                  end
        SongError.new(message).tap { |better| better.set_backtrace(error.backtrace) }
      end

      def self.needs_play(name) = "#{name} #{NEEDS_PLAY}.#{name}"

      def self.needs_notes(name)
        "#{name} needs notes before it, such as it.#{name} in a block, or play(:c4, :e4).#{name}"
      end
      private_class_method :needs_notes

      Array.include(self)
    end
  end
end
