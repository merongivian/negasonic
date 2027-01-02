# frozen_string_literal: true

module Negasonic
  module DSL
    # Some lines, or those of a cycle, that change as one list of notes: reverse { play :c4, :e4; play :g4 }
    # What is in lists and phrases is in it too.
    class Joined < ChangedPhrase
      # The notes in the order of a reverse, a shuffle or a rotate. Those of a stack play together, so each of its
      # voices has it.
      def self.order(notes, name, *, **)
        notes.public_send(name, *, **).map do |share|
          next share unless share.note.is_a?(Stack)

          share.with(note: Stack.new(share.note.choices.map { |voice| order(voice, name, *, **) }))
        end
      end

      # A cycle gets its lines later.
      def initialize(lines, song, &)
        super([Share.new(lines, 1, song)], &)
        @song = song
      end

      private

      def notes_in(turn)
        @maybes = 0
        join(notes_of(Alternate.pick(@notes, turn), turn))
      end

      def notes_of_example(number) = notes_in(number)

      # Every single note, with its part of the time.
      def notes_of(line, turn)
        case line
        when Share then notes_of(line.note, turn)
        when Array then line.flat_map { |one| Share.fill(notes_of(one, turn), Share.size_of(one)) }
        when Stack then Share.stack(line.choices.map { |voice| join(notes_of(voice, turn)) })
        when Maybe then notes_of_maybe(line, turn)
        else [Share.new(line, 1, @song)]
        end
      end

      # Decided here, because its notes play together, and not in their new places. Those that don't play are silent.
      def notes_of_maybe(maybe, turn)
        luck = maybe.dice ? maybe.dice.roll(turn, @maybes += 1).rand : 0
        notes = notes_of(maybe.note, turn)
        time = Share.sum(notes)
        start = 0
        notes.map do |share|
          chance = maybe.chance_of(share, Rational(start, time))
          start += share.size
          luck < chance ? share : share.maybe(0, maybe.dice)
        end
      end

      # A hold is more time for the note before it, which it stays with.
      def join(notes)
        notes.slice_before { |share| !share.hold? }.flat_map do |share, *holds|
          share.hold? ? [share, *holds] : [share.with(size: Share.sum([share, *holds]))]
        end
      end
    end
  end
end
