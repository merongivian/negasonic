# frozen_string_literal: true

module Negasonic
  module DSL
    # One of the changes after a play, such as every(cycle: 4) { it.reverse }. A song writes it once, and it runs in
    # each turn of its cycle, with the notes that the one before it left.
    class Change
      # These say when or where, so they need to know what to do: a block, or the next change after the dot.
      CONDITIONS = %i[every sometimes maybe peek steps].freeze
      # The song does these, and the others are what Ruby's lists can do.
      BY_THE_SONG = [*CONDITIONS, :rhythm, :stack, :expand].freeze
      NEEDS_BLOCK = "every, sometimes, maybe, peek and steps need to know what to change, such as " \
                    ".every(cycle: 4) { it.reverse }"
      private_constant :NEEDS_BLOCK

      attr_reader :name, :arguments, :options, :block, :dice

      # `locations` are where the song wrote it.
      def initialize(name, locations, arguments, options, block)
        @name = name
        @locations = locations
        @arguments = arguments
        @options = options
        @block = block
      end

      def waiting? = @block.nil? && CONDITIONS.include?(@name)

      # Whether it chooses some of the notes, and not all of them or none.
      def chooses? = %i[peek steps].include?(@name) || (@name == :every && @options[:notes])

      # Whether the plays that it's around change as one list. A reverse, for example, puts the last play first.
      def joins? = chooses? || %i[reverse shuffle rotate late expand].include?(@name)

      # Whether it is for each play on its own, as in reverse(:each) { play :c4, :e4 }
      def each? = @options.fetch(:each) { @arguments.include?(:each) }

      # The same one, without saying so.
      def for_notes = Change.new(@name, @locations, @arguments - [:each], @options.except(:each), @block)

      # The same one, for the notes of each play of a phrase.
      def in_each_play
        Change.new(:then, @locations, [], {}, proc { |plays| PhrasePlay.each_of(plays) { |notes| apply(notes) } })
      end

      # The same one, with another as its block, which in a maybe gets one note.
      def around(other)
        dup.tap { |copy| copy.block = proc { |notes| other.apply([*notes]) } }
      end

      # The same one, with dice of its own, so that it falls the same for all the plays that it's around.
      def with_dice(dice) = dup.tap { |copy| copy.dice = dice }

      def apply(notes)
        SongBlock.new(method(:changed)).change(notes)
      rescue StandardError => e
        e.set_backtrace([*e.backtrace[0...-caller.size], *backtrace]) if e.backtrace_locations
        raise e
      end

      # For the editor, to light it up with the notes that it changes.
      def call = @call ||= Code::SongText.calls(@name, @locations).first

      def mistake(message = NEEDS_BLOCK) = SongError.new(message).tap { |error| error.set_backtrace(backtrace) }

      protected

      attr_writer :block, :dice

      private

      def changed(notes)
        return notes.first.song.apply(self, notes) if BY_THE_SONG.include?(@name)

        notes.public_send(@name, *@arguments, **@options.except(:each), &@block)
      end

      # As if it ran where it is written, so that a mistake shows its line.
      def backtrace = @locations.map(&:to_s)
    end
  end
end
