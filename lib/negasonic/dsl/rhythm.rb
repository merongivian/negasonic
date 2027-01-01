# frozen_string_literal: true

module Negasonic
  module DSL
    # Lets a list of notes play with a rhythm, one after the other: [:c4, :e4].rhythm("x..x") is [:c4, :r, :r, :e4]
    # It can also spread them over some steps: rhythm(3, of: 8) is rhythm("x..x..x.")
    module Rhythm
      NO_BLOCK = "rhythm takes no block after a list. What changes goes after it: it.rhythm(\"x..x\") + 12"
      private_constant :NO_BLOCK
      # For the one without a list before it. See Patterns.
      NEEDS_BLOCK = 'rhythm needs a block, or a list before it: rhythm("x..x") { play :c4, :e4 } ' \
                    'or [:c4, :e4].rhythm("x..x")'
      AFTER_A_LIST = 'Here rhythm goes after the list: notes.rhythm("x..x")'

      def rhythm(hits, of: nil, &block)
        if any? && Share.list?(self)
          return ListChanges.change(self, Change.new(:rhythm, caller_locations, [hits], { of: of }, block))
        end
        raise SongError, NO_BLOCK if block

        Rhythm.place(self, hits, of)
      end

      def self.place(list, hits, of)
        notes = list.select { |note| sounds?(note) }
        steps = steps(hits, of)
        return list if notes.empty?

        next_ones = notes.cycle
        made = steps.map { |step| step == "x" ? next_ones.next : rest(notes.first) }
        Share.list?(list) ? Share.same_size(made, Share.sum(list)) : made
      end

      # An "x" for each note, and a "." for each silence.
      def self.steps(hits, of)
        return read(hits) if hits.is_a?(String) && of.nil?
        return spread(["x"] * hits, ["."] * (of - hits)) if [hits, of].all?(Integer) && hits.between?(0, of) && of >= 1

        raise SongError, "rhythm takes a text, or how many notes in how many steps: " \
                         'rhythm("x..x..x.") or rhythm(3, of: 8)'
      end

      # Rests and holds don't, so they get no x.
      def self.sounds?(note)
        return note.sounds? if note.is_a?(Share)

        ![*Cycle::RESTS, *Cycle::HOLDS].include?(Code::WrittenNote.plain(note))
      end

      def self.rest(note) = note.is_a?(Share) ? note.change { |step| step.with(note: nil) } : :r

      def self.read(text)
        steps = text.delete(" ").chars
        return steps if steps.any? && steps.all? { |step| %w[x .].include?(step) }

        raise SongError, 'A rhythm has an x for each note and a dot for each silence, such as rhythm("x..x")'
      end

      # As evenly as it can: it joins one piece of each kind until the second has at most one left.
      def self.spread(first, second)
        pairs = [first.size, second.size].min
        return (first + second).join.chars if pairs.zero? || second.one?

        spread(first.zip(second).first(pairs).map(&:join), first.drop(pairs) + second.drop(pairs))
      end
      private_class_method :read, :spread

      Array.include(self)
    end
  end
end
