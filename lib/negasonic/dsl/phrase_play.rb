# frozen_string_literal: true

module Negasonic
  module DSL
    # One of the plays of a phrase, which is one note in the list that the changes after the phrase get.
    class PhrasePlay < Share
      ONLY_ONE = "each is for several plays, such as reverse(:each) { play :c4, :e4 }, or play(riff).reverse(:each) " \
                 "for those of a phrase. Here there is only one"
      private_constant :ONLY_ONE

      # Gives the block the notes of each play, as a list, and puts what it makes of them in the same time.
      def self.each_of(plays, &)
        raise SongError, ONLY_ONE unless plays.all?(PhrasePlay)

        plays.map { |play| play.change_notes(&) }
      end

      def change_notes(&) = with(note: changed(note, &))

      private

      def changed(notes, &)
        case notes
        when Stack then notes.map { |voice| phrase?(voice) ? PhrasePlay.each_of(voice, &) : changed(voice, &) }
        when Alternate, Maybe then notes.map { |one| changed(one, &) }
        else yield(Share.list?(notes) ? notes : Share.each_of([*notes], song))
        end
      end

      # A stack after a phrase has its plays in each voice.
      def phrase?(voice) = voice.is_a?(Array) && voice.all?(PhrasePlay)
    end
  end
end
