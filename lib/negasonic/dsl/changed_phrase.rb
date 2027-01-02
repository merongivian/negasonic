# frozen_string_literal: true

module Negasonic
  module DSL
    # The plays of a phrase with changes after it. Each play does its own changes first, in the same turn.
    class ChangedPhrase < Changed
      private

      def notes_in(turn) = @notes.map { |play| play.pick(turn) }

      # As many as its plays need to show all of theirs.
      def fewest = @notes.flat_map { |play| changed_in_it(play) }.map { |changed| changed.choices.size }.max || 1

      def changed_in_it(notes)
        case notes
        when Changed then [notes]
        when Array then notes.map { |one| changed_in_it(one) }.flatten(1)
        when Alternate then changed_in_it(notes.choices)
        when Maybe, Share then changed_in_it(notes.note)
        else []
        end
      end

      def notes_of_example(number, notes = @notes)
        case notes
        when Changed then notes.choices[number % notes.choices.size]
        when Share then notes.with(note: notes_of_example(number, notes.note))
        when Array, Alternate, Maybe then notes.map { |one| notes_of_example(number, one) }
        else notes
        end
      end
    end
  end
end
