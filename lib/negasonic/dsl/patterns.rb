# frozen_string_literal: true

module Negasonic
  module DSL
    # Notes that change each time that their cycle plays. They go in a play, as in play :c4, alternate(:e4, :g4), or in
    # a block with a line for each one: alternate { play :e4; play :g4 }
    # In all of them, a list is like one note, and a number is a note unless it has a name.
    module Patterns
      # Notes that take turns: alternate(:e4, :g4)
      def alternate(*notes, &block) = pattern(notes, block) { |lines| Alternate.new(lines) }
      def alt(...) = alternate(...)

      # One of its notes, at random: choose(:e4, :g4)
      def choose(*notes, &block) = pattern(notes, block) { |lines| Choose.new(lines) }

      # Its notes at the same time: stack(:c4, :e4, :g4)
      def stack(*notes, &block) = pattern(notes, block) { |lines| Stack.new(lines) }

      # The next notes in each cycle, normally 4: steps(:c4, :e4, :g4, per_cycle: 2) takes turns with [:c4, :e4],
      # [:g4, :c4] and [:e4, :g4]
      def steps(*notes, per_cycle: Song::BEATS_PER_CYCLE, &block)
        pattern(notes, block) { |lines| Alternate.new(lines.cycle.each_slice(per_cycle).first(lines.size)) }
      end

      # Notes that play only some of the times. Each one has its own chance: maybe(:hat, :snare, chance: 0.8)
      def maybe(*notes, chance: 0.5, &block)
        pattern(notes, block) { |lines| lines.map { |line| Maybe.new(line, chance) } }
      end

      private

      # What the given block makes of the notes in brackets, or of the lines of the song's block. That one is a line
      # itself, of the block around it.
      def pattern(notes, song_block)
        return yield(notes) unless song_block
        raise SongError, "Give the notes in brackets or in a block, but not both" if notes.any?

        yield(collect(&song_block)).tap { |made| add(made) }
      end
    end
  end
end
