# frozen_string_literal: true

module Negasonic
  module DSL
    # Lets a list of notes go forwards and then backwards: [:c4, :e4].palindrome is [:c4, :e4, :e4, :c4]
    module Palindrome
      AROUND = "palindrome goes after a play, or after a phrase with several: riff = phrase { play :c4, :e4 } " \
               "and then play(riff).palindrome"

      def palindrome = self + Palindrome.backwards(self)

      # In a phrase, the plays and the notes in them.
      def self.backwards(notes)
        return notes.reverse unless notes.any? && notes.all?(PhrasePlay)

        PhrasePlay.each_of(notes.reverse) { |inside| backwards(inside) }
      end

      Array.include(self)
    end
  end
end
