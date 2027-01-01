# frozen_string_literal: true

module Negasonic
  module DSL
    # What a list can do, for a single note too: notes.map { |note| note.repeat(2) }
    module OneNote
      def repeat(...) = [self].repeat(...)
      def rhythm(...) = [self].rhythm(...)
      def plus(semitones) = self + semitones
      def minus(semitones) = self - semitones

      [Share, Code::WrittenNote].each { |note| note.include(self) }
    end
  end
end
